// Compatibility executor for the two migrations that add columns and dependent
// keys in a single ALTER. Historical SQL/checksums remain unchanged.
async function applyTiDBMigration(db, name, sql) {
  if (!['009_group_privacy_interactions.sql', '011_marketplace_messages.sql'].includes(name)) return false;
  const statements = sql.split(';').map(s => s.trim()).filter(Boolean);
  async function column(table, definition) {
    const [, name, type] = definition.match(/^(\w+)\s+(BIGINT UNSIGNED|VARCHAR\(\d+\)|ENUM\([^)]*\)|TIMESTAMP)/i) || [];
    if (!name) throw new Error('Unsupported compatibility column');
    const [rows] = await db.query('SELECT COLUMN_TYPE,IS_NULLABLE FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=? AND COLUMN_NAME=?', [table, name]);
    if (!rows.length) await db.query('ALTER TABLE ' + table + ' ADD COLUMN ' + definition);
    else {
      const actual = rows[0].COLUMN_TYPE.toLowerCase().replace(/bigint\(\d+\)/, 'bigint');
      const nullable = !/NOT NULL|PRIMARY KEY/i.test(definition);
      if (actual !== type.toLowerCase() || (rows[0].IS_NULLABLE === 'YES') !== nullable) throw new Error('Existing column differs: ' + table + '.' + name);
    }
  }
  async function index(table, clause) {
    const match = clause.match(/^(?:(UNIQUE) KEY|INDEX|PRIMARY KEY)\s*(\w+)?\s*\(([^)]+)\)/i);
    if (!match) throw new Error('Unsupported compatibility index');
    const primary = clause.startsWith('PRIMARY KEY');
    const name = primary ? 'PRIMARY' : match[2];
    const columns = match[3].replace(/\s/g, '');
    const [rows] = await db.query('SELECT COLUMN_NAME,NON_UNIQUE FROM information_schema.STATISTICS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME=? AND INDEX_NAME=? ORDER BY SEQ_IN_INDEX', [table, name]);
    if (!rows.length) await db.query('ALTER TABLE ' + table + ' ADD ' + clause);
    else if (rows.map(r => r.COLUMN_NAME).join(',') !== columns || Number(rows[0].NON_UNIQUE) !== (primary || match[1] ? 0 : 1)) throw new Error('Existing index differs: ' + table + '.' + name);
  }
  async function foreignKey(table, clause) {
    const match = clause.match(/FOREIGN KEY\s*\((\w+)\)\s+REFERENCES (\w+)\((\w+)\)\s+ON DELETE (CASCADE|SET NULL)/i);
    if (!match) throw new Error('Unsupported compatibility foreign key');
    const [, column, target, targetColumn, rule] = match;
    const [rows] = await db.query('SELECT k.REFERENCED_TABLE_NAME,k.REFERENCED_COLUMN_NAME,r.DELETE_RULE FROM information_schema.KEY_COLUMN_USAGE k JOIN information_schema.REFERENTIAL_CONSTRAINTS r ON r.CONSTRAINT_SCHEMA=k.CONSTRAINT_SCHEMA AND r.CONSTRAINT_NAME=k.CONSTRAINT_NAME AND r.TABLE_NAME=k.TABLE_NAME WHERE k.TABLE_SCHEMA=DATABASE() AND k.TABLE_NAME=? AND k.COLUMN_NAME=? AND k.REFERENCED_TABLE_NAME IS NOT NULL', [table, column]);
    if (!rows.length) await db.query('ALTER TABLE ' + table + ' ADD ' + clause);
    else if (rows.length !== 1 || rows[0].REFERENCED_TABLE_NAME !== target || rows[0].REFERENCED_COLUMN_NAME !== targetColumn || rows[0].DELETE_RULE !== rule) throw new Error('Existing foreign key differs: ' + table + '.' + column);
  }
  for (const statement of statements) {
    if (statement.startsWith('CREATE TABLE ')) {
      const table = statement.match(/^CREATE TABLE (\w+)/)[1];
      await db.query(statement.replace('CREATE TABLE ', 'CREATE TABLE IF NOT EXISTS '));
      const lines = statement.slice(statement.indexOf('(') + 1, statement.lastIndexOf(') ENGINE')).split('\n').map(s => s.trim().replace(/,$/, '')).filter(Boolean);
      for (const line of lines) {
        if (/FOREIGN KEY/.test(line)) await foreignKey(table, line);
        else if (/^(PRIMARY KEY|UNIQUE KEY|INDEX)/.test(line)) await index(table, line);
        else await column(table, line);
      }
    } else {
      const [, table, rest] = statement.match(/^ALTER TABLE (\w+)\s+([\s\S]+)$/);
      // Split only between ADD clauses, never commas inside enums/indexes.
      for (const clause of rest.split(/,\s*(?=ADD\s)/)) {
        if (clause.startsWith('ADD COLUMN ')) await column(table, clause.slice(11));
        else if (/FOREIGN KEY/.test(clause)) await foreignKey(table, clause.slice(4));
        else await index(table, clause.slice(4));
      }
    }
  }
  return true;
}
module.exports = { applyTiDBMigration };
