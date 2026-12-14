const {test}=require('node:test');
const assert=require('node:assert/strict');
const {randomUUID}=require('node:crypto');
const app=require('../src/app');
const pool=require('../src/db/pool');

test('private groups and group post interactions',async t=>{
  assert.ok(['localhost','127.0.0.1','::1'].includes(process.env.DB_HOST||'localhost'));
  const server=app.listen(0,'127.0.0.1');
  await new Promise(resolve=>server.once('listening',resolve));
  const base=`http://127.0.0.1:${server.address().port}/api`,users=[];
  async function request(method,path,token,body){
    const result=await fetch(base+path,{method,headers:{'Content-Type':'application/json',...(token?{Authorization:`Bearer ${token}`}:{})},...(body?{body:JSON.stringify(body)}:{})});
    return {status:result.status,data:result.status===204?null:await result.json()};
  }
  async function account(){
    const key=randomUUID().replaceAll('-','');
    const result=await request('POST','/auth/signup',null,{name:'Privacy fixture',email:`${key}@example.invalid`,phone:key.slice(0,20),password:randomUUID()});
    assert.equal(result.status,201);users.push(result.data.user.id);return {id:result.data.user.id,token:result.data.accessToken};
  }
  try {
    const owner=await account(),applicant=await account(),outsider=await account();
    const create=await request('POST','/groups',owner.token,{name:'Private fixture',description:'Visible description',visibility:'private'});
    assert.equal(create.status,201);const group=create.data.id,path=`/groups/${group}`;
    const posted=await request('POST',`${path}/posts`,owner.token,{content:'Members only content',image_url:'/uploads/group-fixture.png'});
    assert.equal(posted.status,201);const postId=posted.data.id,postPath=`${path}/posts/${postId}`;
    await t.test('discoverability never exposes private posts, comments or members',async()=>{
      const list=await request('GET','/groups',applicant.token);
      assert.ok(list.data.groups.some(g=>g.id===group&&g.visibility==='private'));
      const detail=await request('GET',path,applicant.token);
      assert.equal(detail.status,200);assert.equal(detail.data.can_view_posts,false);assert.deepEqual(detail.data.posts,[]);
      assert.equal((await request('GET',`${path}/members`,applicant.token)).status,403);
      assert.equal((await request('GET',`${postPath}/comments`,applicant.token)).status,403);
      assert.equal((await request('POST',`${postPath}/like`,applicant.token,{})).status,403);
      assert.equal((await request('POST',`${postPath}/comments`,applicant.token,{content:'Bypass'})).status,403);
      assert.equal((await request('PUT',path,applicant.token,{name:'Hijack',description:'Bad',visibility:'public'})).status,403);
    });
    await t.test('requests are unique; only owner can reject or approve; applicant can cancel',async()=>{
      const results=await Promise.all([request('PUT',`${path}/membership`,applicant.token,{}),request('PUT',`${path}/membership`,applicant.token,{})]);
      assert.ok(results.every(r=>r.status===200&&!r.data.joined&&r.data.request_status==='pending'));
      assert.equal((await request('GET',path,applicant.token)).data.can_view_posts,false);
      const pending=await request('GET',`${path}/requests`,owner.token);assert.equal(pending.data.requests.length,1);
      assert.equal((await request('GET',`${path}/requests`,outsider.token)).status,403);
      assert.equal((await request('PUT',`${path}/requests/${applicant.id}`,applicant.token,{action:'accept'})).status,403);
      assert.equal((await request('PUT',`${path}/requests/${applicant.id}`,owner.token,{action:'reject'})).status,200);
      assert.equal((await request('GET',path,applicant.token)).data.request_status,'rejected');
      await request('PUT',`${path}/membership`,applicant.token,{});
      await request('DELETE',`${path}/membership`,applicant.token);
      assert.equal((await request('PUT',`${path}/requests/${applicant.id}`,owner.token,{action:'accept'})).status,404);
      await request('PUT',`${path}/membership`,applicant.token,{});
      assert.equal((await request('PUT',`${path}/requests/${applicant.id}`,owner.token,{action:'accept'})).status,200);
      const detail=await request('GET',path,applicant.token);
      assert.equal(detail.data.joined,true);assert.equal(detail.data.can_view_posts,true);assert.equal(detail.data.posts[0].content,'Members only content');assert.equal(detail.data.posts[0].image_url,'/uploads/group-fixture.png');
      assert.equal((await request('GET',`${path}/members`,applicant.token)).data.members.length,2);
      assert.ok((await request('GET','/community/notifications',applicant.token)).data.notifications.some(n=>n.group_id===group&&n.kind==='group_join_accepted'));
    });
    await t.test('member likes toggle once and comments enforce membership and moderation',async()=>{
      assert.deepEqual((await request('POST',`${postPath}/like`,applicant.token,{})).data,{like_count:1,liked_by_me:true});
      assert.equal((await request('GET',path,applicant.token)).data.posts[0].liked_by_me,1);
      assert.deepEqual((await request('POST',`${postPath}/like`,applicant.token,{})).data,{like_count:0,liked_by_me:false});
      assert.equal((await request('POST',`${postPath}/comments`,applicant.token,{content:'   '})).status,400);
      const comment=await request('POST',`${postPath}/comments`,applicant.token,{content:'Helpful farming tip'});assert.equal(comment.status,201);
      assert.equal((await request('GET',path,owner.token)).data.posts[0].comment_count,1);
      assert.equal((await request('GET',`${postPath}/comments`,owner.token)).data.comments[0].content,'Helpful farming tip');
      assert.equal((await request('DELETE',`${postPath}/comments/${comment.data.id}`,outsider.token)).status,403);
      assert.equal((await request('DELETE',`${postPath}/comments/${comment.data.id}`,owner.token)).status,204);
      assert.ok((await request('GET','/community/notifications',owner.token)).data.notifications.some(n=>n.group_post_id===postId&&n.kind==='group_comment'));
    });
    await t.test('privacy edits keep existing members; removed members lose private access',async()=>{
      await request('PUT',path,owner.token,{name:'Private fixture',description:'Visible description',visibility:'public'});
      assert.equal((await request('GET',path,outsider.token)).data.posts.length,1);
      assert.equal((await request('GET',`${postPath}/comments`,outsider.token)).status,200);
      assert.equal((await request('POST',`${postPath}/like`,outsider.token,{})).status,403);
      await request('PUT',path,owner.token,{name:'Private fixture',description:'Visible description',visibility:'private'});
      assert.equal((await request('GET',path,applicant.token)).data.joined,true);
      assert.equal((await request('GET',path,outsider.token)).data.posts.length,0);
      await request('DELETE',`${path}/members/${applicant.id}`,owner.token);
      assert.equal((await request('GET',`${postPath}/comments`,applicant.token)).status,403);
      assert.equal((await request('POST',`${postPath}/comments`,applicant.token,{content:'No access'})).status,403);
    });
    await t.test('notification actions remain private to their recipient',async()=>{
      const items=(await request('GET','/community/notifications',owner.token)).data.notifications;
      const notification=items.find(n=>n.group_id===group);assert.ok(notification);
      await request('PUT','/community/notifications/read',owner.token,{id:notification.id});
      await request('PUT','/community/notifications/read',outsider.token,{id:notification.id,is_read:false});
      assert.equal((await request('GET','/community/notifications',owner.token)).data.notifications.find(n=>n.id===notification.id).is_read,1);
      await request('PUT','/community/notifications/read',owner.token,{id:notification.id,is_read:false});
      assert.equal((await request('GET','/community/notifications',owner.token)).data.notifications.find(n=>n.id===notification.id).is_read,0);
      assert.equal((await request('DELETE',`/community/notifications/${notification.id}`,outsider.token)).status,404);
      assert.equal((await request('DELETE',`/community/notifications/${notification.id}`,owner.token)).status,204);
      assert.equal((await request('PUT','/community/notifications/read',owner.token,{is_read:false})).status,400);
    });
    await t.test('group deletion cascades likes, comments and join requests',async()=>{
      await request('POST',`${postPath}/like`,owner.token,{});
      await request('POST',`${postPath}/comments`,owner.token,{content:'To be removed'});
      await request('PUT',`${path}/membership`,outsider.token,{});
      assert.equal((await request('DELETE',path,owner.token)).status,204);
      for(const [table,column,value] of [['group_post_likes','post_id',postId],['group_post_comments','post_id',postId],['group_join_requests','group_id',group],['notifications','group_id',group]]) {
        const [[result]]=await pool.query(`SELECT COUNT(*) count FROM ${table} WHERE ${column}=?`,[value]);assert.equal(result.count,0);
      }
    });
  } finally {
    if(users.length) await pool.query('DELETE FROM users WHERE id IN (?)',[users]);
    server.closeAllConnections();await new Promise(resolve=>server.close(resolve));await pool.end();
  }
});
