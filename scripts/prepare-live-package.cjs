// Backend-only, explicit allowlist. Never copies laptop env, uploads, APKs or DB data.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const root = path.resolve(__dirname, '..');
const destination = path.join(root, 'artifacts', 'live-source');
const directories = ['backend/src', 'backend/public', 'backend/scripts', 'backend/test'];
const singles = ['backend/package.json', 'backend/package-lock.json', 'backend/.env.live.example',
  'render.yaml', 'DEPLOYMENT.md', 'LIVE_LAUNCH.md'];
const files = [];
function visit(relative) {
  for (const item of fs.readdirSync(path.join(root, relative), { withFileTypes: true })) {
    if (item.isSymbolicLink()) throw new Error('Unexpected symlink in deployment source');
    const name = `${relative}/${item.name}`;
    if (item.isDirectory()) visit(name);
    else if (/\.(js|json|sql|html|css|md)$/.test(name)) files.push(name);
    else throw new Error(`Unexpected deployment source extension: ${name}`);
  }
}
directories.forEach(visit);
files.push(...singles);
// Refuse known local secret values in publicable source, without displaying values.
const dotenv = require('../backend/node_modules/dotenv');
const privateFiles = ['backend/.env', 'backend/.env.live'];
const secrets = privateFiles.filter(p => fs.existsSync(path.join(root, p))).flatMap(p =>
  Object.entries(dotenv.parse(fs.readFileSync(path.join(root, p))))
    .filter(([key, value]) => /SECRET|PASSWORD|API_KEY/.test(key) && value.length >= 8)
    .map(([, value]) => value));
for (const relative of files) {
  const content = fs.readFileSync(path.join(root, relative));
  if (secrets.some(secret => content.includes(Buffer.from(secret)))) throw new Error(`Local secret detected in ${relative}`);
}
fs.mkdirSync(destination, { recursive: true });
const manifest = {};
for (const relative of files) {
  const target = path.join(destination, relative);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, fs.readFileSync(path.join(root, relative), 'utf8').replace(/\r\n/g, '\n'));
  manifest[relative] = crypto.createHash('sha256').update(fs.readFileSync(target)).digest('hex');
}
fs.writeFileSync(path.join(destination, '.gitignore'), '**/.env*\n!**/.env.live.example\n**/node_modules/\n**/uploads/\n**/*.log\n**/*.pem\n**/*.key\n');
fs.writeFileSync(path.join(destination, '.gitattributes'), '* text=auto eol=lf\n');
fs.writeFileSync(path.join(destination, 'README.md'), '# Khet-Khamar live API\n\nPrivate backend-only deployment snapshot. Flutter/LAN development stays in the laptop project. See LIVE_LAUNCH.md for activation and DEPLOYMENT.md for configuration. No users, uploads, credentials or APKs are included.\n\nRender uses render.yaml; automatic deployment is off. Live data starts fresh in khet_khamar_live. Do not run the full database test suite against cloud accounts.\n');
fs.writeFileSync(path.join(destination, 'SOURCE_MANIFEST.json'), JSON.stringify(manifest, null, 2) + '\n');
console.log(`Prepared ${files.length} allowlisted files in artifacts/live-source. Known local secret-value check passed.`);
