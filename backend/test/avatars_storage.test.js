const { test } = require('node:test');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const fs = require('node:fs/promises');
const path = require('node:path');
const app = require('../src/app');
const pool = require('../src/db/pool');
const { databaseConfig } = require('../src/db/config');
const { storeImage } = require('../src/services/image_storage');
const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==','base64');

test('avatar upload persists per-user, appears on posts, rejects spoofed files and removes safely', async () => {
  assert.ok(['localhost','127.0.0.1','::1'].includes(process.env.DB_HOST || 'localhost'));
  const server=app.listen(0,'127.0.0.1');await new Promise(r=>server.once('listening',r));
  const base=`http://127.0.0.1:${server.address().port}/api`;
  const ids=[], files=[];
  try {
    const accounts=[];
    for(let i=0;i<2;i++) {
      const id=randomUUID().replaceAll('-','');
      const res=await fetch(base+'/auth/signup',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({name:'Avatar fixture',email:id+'@example.invalid',phone:id.slice(0,20),password:randomUUID()})});
      assert.equal(res.status,201);const a=await res.json();accounts.push(a);ids.push(a.user.id);
    }
    const [a,b]=accounts;
    const auth={Authorization:`Bearer ${a.accessToken}`};
    const form=new FormData();form.append('image',new Blob([png],{type:'image/png'}),'avatar.html');
    const uploaded=await fetch(base+'/users/me/avatar',{method:'POST',headers:auth,body:form});
    assert.equal(uploaded.status,201);const {avatar_url}=await uploaded.json();files.push(path.join(__dirname,'../uploads',path.basename(avatar_url)));
    assert.match(avatar_url,/^\/uploads\/[\w-]+\.png$/);
    assert.equal((await(await fetch(base+'/users/me',{headers:auth})).json()).avatar_url,avatar_url);
    assert.equal((await(await fetch(base+'/users/me',{headers:{Authorization:`Bearer ${b.accessToken}`}})).json()).avatar_url,null);
    const post=await(await fetch(base+'/posts',{method:'POST',headers:{...auth,'Content-Type':'application/json'},body:JSON.stringify({content:'Avatar propagation'})})).json();
    assert.equal(post.author_avatar_url,avatar_url);
    const spoof=new FormData();spoof.append('image',new Blob(['not an image'],{type:'image/png'}),'fake.png');
    assert.equal((await fetch(base+'/users/me/avatar',{method:'POST',headers:auth,body:spoof})).status,400);
    assert.equal((await(await fetch(base+'/users/me',{headers:auth})).json()).avatar_url,avatar_url);
    assert.equal((await fetch(base+'/users/me',{method:'PUT',headers:{...auth,'Content-Type':'application/json'},body:JSON.stringify({name:'Avatar fixture',district:'Dhaka',avatar_url:'https://bad.invalid/image'})})).status,400);
    assert.equal((await fetch(base+'/users/me/avatar',{method:'DELETE',headers:auth})).status,200);
    assert.equal((await(await fetch(base+'/users/me',{headers:auth})).json()).avatar_url,null);
    assert.equal((await fetch(base+'/users/me/avatar',{method:'DELETE'})).status,401);
  } finally {
    if(ids.length) await pool.query('DELETE FROM users WHERE id IN (?)',[ids]);
    for(const file of files) await fs.unlink(file).catch(()=>{});
    await new Promise(r=>server.close(r));await pool.end();
  }
});
test('live database uses verified TLS and laptop database remains local',()=>{
  assert.equal(databaseConfig({}).ssl,undefined);
  assert.equal(databaseConfig({NODE_ENV:'production',DB_SSL:'true'}).ssl.rejectUnauthorized,true);
  assert.throws(()=>databaseConfig({NODE_ENV:'production'}),/require DB_SSL/);
});
test('cloud images return persistent HTTPS URLs and remove only temporary uploaded file',async()=>{
  const folder=await fs.mkdtemp(path.join(require('node:os').tmpdir(),'khet-image-'));
  const file={path:path.join(folder,'fixture.png'),filename:'fixture.png',mimetype:'image/png'};
  await fs.writeFile(file.path,png);
  try {
    let call;
    const url=await storeImage(file,{env:{NODE_ENV:'production',UPLOAD_DRIVER:'cloudinary',CLOUDINARY_CLOUD_NAME:'fixture',CLOUDINARY_API_KEY:'fixture',CLOUDINARY_API_SECRET:'fixture'},cloud:{uploader:{upload:async(p,options)=>{call={p,options};return {secure_url:'https://res.cloudinary.com/fixture/image/upload/example.png'};}}}});
    assert.match(url,/^https:\/\/res.cloudinary.com/);assert.equal(call.options.overwrite,false);
    await assert.rejects(fs.stat(file.path),{code:'ENOENT'});
  } finally { await fs.unlink(file.path).catch(()=>{}); await fs.rmdir(folder); }
});
