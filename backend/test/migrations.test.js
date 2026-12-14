const {test}=require('node:test');
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const path=require('node:path');
const mysql=require('mysql2/promise');
require('dotenv').config({path:path.join(__dirname,'../.env')});
test('fresh database migrations apply in order and rerun safely',async()=>{
  assert.ok(['localhost','127.0.0.1','::1'].includes(process.env.DB_HOST||'localhost'));
  const name=`khet_verify_${Date.now()}`;
  assert.match(name,/^khet_verify_\d+$/);
  const db=await mysql.createConnection({host:process.env.DB_HOST||'localhost',port:process.env.DB_PORT||3306,user:process.env.DB_USER||'root',password:process.env.DB_PASSWORD||''});
  let created=false;
  try{
    await db.query(`CREATE DATABASE ${name} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci`);created=true;
    const options={env:{...process.env,DB_NAME:name},encoding:'utf8',timeout:30000};
    execFileSync(process.execPath,[path.join(__dirname,'../scripts/migrate.js')],options);
    const repeat=execFileSync(process.execPath,[path.join(__dirname,'../scripts/migrate.js')],options);
    assert.ok(!repeat.includes('Applying:'));
    const [[count]]=await db.query(`SELECT COUNT(*) AS n FROM ${name}.schema_migrations`);assert.equal(count.n,12);
  }finally{if(created)await db.query(`DROP DATABASE ${name}`);await db.end();}
});
