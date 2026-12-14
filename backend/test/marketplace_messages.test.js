const {test}=require('node:test');
const assert=require('node:assert/strict');
const {randomUUID}=require('node:crypto');
const app=require('../src/app');
const pool=require('../src/db/pool');
test('marketplace threads, unread scope, profiles and saved state',async t=>{
  assert.ok(['localhost','127.0.0.1','::1'].includes(process.env.DB_HOST||'localhost'));
  const server=app.listen(0,'127.0.0.1'); await new Promise(r=>server.once('listening',r));
  const users=[]; const base=`http://127.0.0.1:${server.address().port}/api`;
  async function req(method,path,who,body){
    const r=await fetch(base+path,{method,headers:{...(who?{Authorization:`Bearer ${who.token}`} : {}),...(body?{'Content-Type':'application/json'}:{})},...(body?{body:JSON.stringify(body)}:{})});
    return {status:r.status,data:r.status===204?null:await r.json()};
  }
  async function account(role){
    const key=randomUUID().replaceAll('-','');
    const r=await req('POST','/auth/signup',null,{name:'Chat fixture',email:key+'@example.invalid',phone:key.slice(0,20),password:randomUUID()});
    assert.equal(r.status,201); users.push(r.data.user.id);
    if(role==='seller')await pool.query("UPDATE users SET role='seller' WHERE id=?",[r.data.user.id]);
    return {id:r.data.user.id,token:r.data.accessToken};
  }
  try {
    const seller=await account('seller'),buyer=await account(),stranger=await account();
    const create=await req('POST','/listings',seller,{title:'Chat fixture item',description:'Test item',category:'crops',price:25,unit:'kg',district:'Dhaka',thana:'Savar'});
    assert.equal(create.status,201); const listing=create.data.id;
    let thread,threadB,message;
    await t.test('buyers can enquire without connections; personal chat stays restricted',async()=>{
      assert.equal((await req('POST',`/messages/${seller.id}`,buyer,{content:'Personal'})).status,403);
      const opened=await req('POST',`/messages/marketplace/${listing}`,buyer,{});
      assert.equal(opened.status,201);thread=opened.data.thread_id;
      assert.equal((await req('POST',`/messages/marketplace/${listing}`,buyer,{})).data.thread_id,thread);
      assert.equal((await req('POST',`/messages/marketplace/${listing}`,seller,{})).status,400);
      const sent=await req('POST',`/messages/${seller.id}`,buyer,{content:'Is this available?',thread_id:thread});
      assert.equal(sent.status,201);message=sent.data.id;
      assert.equal((await req('POST',`/messages/${buyer.id}`,seller,{content:'Yes',thread_id:thread})).status,201);
      assert.equal((await req('GET',`/messages/${buyer.id}?thread_id=${thread}`,seller)).data.messages.length,2);
      assert.equal((await req('GET',`/messages/${seller.id}`,buyer)).data.messages.length,0);
    });
    await t.test('a second buyer cannot read/send/mark another thread, or impersonate the seller',async()=>{
      threadB=(await req('POST',`/messages/marketplace/${listing}`,stranger,{})).data.thread_id;
      assert.notEqual(threadB,thread);
      for(const method of ['GET','POST','PUT']) {
        const path=method==='GET'?`/messages/${seller.id}?thread_id=${thread}`:method==='PUT'?`/messages/${seller.id}/read`:`/messages/${seller.id}`;
        assert.equal((await req(method,path,stranger,method==='GET'?undefined:{content:'Intrusion',thread_id:thread,through_id:message})).status,404);
      }
      assert.equal((await req('POST',`/messages/${stranger.id}`,buyer,{content:'Wrong recipient',thread_id:thread})).status,404);
      assert.equal((await req('POST',`/messages/${seller.id}`,stranger,{content:'Second buyer',thread_id:threadB})).status,201);
    });
    await t.test('unread badge and inbox distinguish personal and listing threads; no bell alert',async()=>{
      const connect=await req('POST','/community/connections',buyer,{user_id:seller.id});
      await req('PUT',`/community/connections/${connect.data.id}`,seller,{action:'accept'});
      const bellBefore=(await req('GET','/community/notifications',seller)).data.unread;
      const personal=await req('POST',`/messages/${seller.id}`,buyer,{content:'Personal hello'});
      assert.equal(personal.status,201);
      assert.equal((await req('GET','/community/notifications',seller)).data.unread,bellBefore);
      assert.equal((await req('GET','/messages/unread',seller)).data.unread,3);
      const inbox=(await req('GET','/messages',seller)).data.conversations;
      assert.equal(inbox.length,3);assert.equal(inbox.filter(c=>c.thread_id!=null).length,2);
      assert.ok(inbox.find(c=>c.thread_id===thread).listing_title);
      await req('PUT',`/messages/${buyer.id}/read`,seller,{thread_id:thread,through_id:personal.data.id});
      assert.equal((await req('GET','/messages/unread',seller)).data.unread,2);
      await req('PUT',`/messages/${buyer.id}/read`,seller,{through_id:personal.data.id});
      assert.equal((await req('GET','/messages/unread',seller)).data.unread,1);
    });
    await t.test('public profile contains relationship but no private credentials/contact fields',async()=>{
      const profile=(await req('GET',`/users/${seller.id}`,buyer)).data;
      assert.equal(profile.connection.status,'accepted');assert.equal(profile.listing_count,1);
      for(const key of ['email','phone','password_hash'])assert.equal(profile[key],undefined);
      assert.equal((await req('GET',`/listings?sellerId=${seller.id}`,buyer)).data.listings.length,1);
      const post=(await req('POST','/posts',seller,{content:'Saved fixture'})).data;
      await req('PUT',`/posts/${post.id}/saved`,buyer,{});
      let feed=(await req('GET',`/posts?userId=${seller.id}`,buyer)).data.posts;
      assert.equal(feed.find(p=>p.id===post.id).saved_by_me,true);
      assert.equal((await req('GET',`/posts?userId=${seller.id}`,stranger)).data.posts.find(p=>p.id===post.id).saved_by_me,false);
      await req('DELETE',`/posts/${post.id}/saved`,buyer);
      feed=(await req('GET',`/posts?userId=${seller.id}`,buyer)).data.posts;
      assert.equal(feed.find(p=>p.id===post.id).saved_by_me,false);
    });
    await t.test('sold and deleted listings preserve history; banned recipients cannot be messaged',async()=>{
      await pool.query("UPDATE listings SET status='sold' WHERE id=?",[listing]);
      const newBuyer=await account();
      assert.equal((await req('POST',`/messages/marketplace/${listing}`,newBuyer,{})).status,409);
      assert.equal((await req('POST',`/messages/marketplace/${listing}`,buyer,{})).data.thread_id,thread);
      assert.equal((await req('GET',`/messages/${seller.id}?thread_id=${thread}`,buyer)).data.thread.status,'sold');
      await req('DELETE',`/listings/${listing}`,seller);
      const history=(await req('GET',`/messages/${seller.id}?thread_id=${thread}`,buyer)).data;
      assert.equal(history.thread.status,'deleted');assert.equal(history.messages.length,2);
      await pool.query('UPDATE users SET is_banned=1 WHERE id=?',[seller.id]);
      assert.equal((await req('POST',`/messages/${seller.id}`,buyer,{content:'Blocked',thread_id:thread})).status,403);
      assert.equal((await req('GET',`/users/${seller.id}`,buyer)).status,404);
    });
  } finally {
    if(users.length) await pool.query('DELETE FROM users WHERE id IN (?)',[users]);
    await new Promise(r=>server.close(r));await pool.end();
  }
});
