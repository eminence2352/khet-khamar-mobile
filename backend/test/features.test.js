const { test } = require('node:test');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const app = require('../src/app');
const pool = require('../src/db/pool');

test('local database API integration', async t => {
  assert.ok(['localhost', '127.0.0.1', '::1'].includes(process.env.DB_HOST || 'localhost'), 'Integration tests require a local database');
  const server = app.listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  const base = `http://127.0.0.1:${server.address().port}/api`;
  const users = [];
  async function request(method, route, token, body) {
    const response = await fetch(base + route, { method, headers: {
      ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(body ? { 'Content-Type': 'application/json' } : {}),
    }, ...(body ? { body: JSON.stringify(body) } : {}) });
    return { status: response.status, data: response.status === 204 ? null : await response.json() };
  }
  async function account(role) {
    const key = randomUUID().replaceAll('-', '');
    const result = await request('POST', '/auth/signup', null, { name: 'Integration fixture', email: `${key}@example.invalid`, phone: key.slice(0, 20), password: randomUUID() });
    assert.equal(result.status, 201);
    users.push(result.data.user.id);
    if (role !== 'basic') await pool.query('UPDATE users SET role=? WHERE id=?', [role, result.data.user.id]);
    return { id: result.data.user.id, token: result.data.accessToken };
  }
  try {
    const seller = await account('seller');
    const buyer = await account('basic');
    let listing;
    const body = { title: `Fixture ${randomUUID()}`, description: 'Integration listing', category: 'crops', price: 42.50, unit: 'kg', district: 'Dhaka', thana: 'Savar' };
    await t.test('listings enforce authentication, roles, validation and ownership', async () => {
      assert.equal((await request('GET', '/listings')).status, 401);
      assert.equal((await request('POST', '/listings', buyer.token, body)).status, 403);
      assert.equal((await request('POST', '/listings', seller.token, { ...body, price: -1 })).status, 400);
      const created = await request('POST', '/listings', seller.token, body);
      assert.equal(created.status, 201); listing = created.data.id;
      const detail = await request('GET', `/listings/${listing}`, buyer.token);
      assert.equal(detail.data.title, body.title);
      assert.equal(Number(detail.data.price), 42.50);
      assert.equal((await request('PUT', `/listings/${listing}`, buyer.token, body)).status, 403);
      assert.equal((await request('DELETE', `/listings/${listing}`, buyer.token)).status, 403);
      const search = await request('GET', `/listings?q=${encodeURIComponent(body.title)}`, buyer.token);
      assert.equal(search.data.listings.length, 1);
      assert.equal((await request('PUT', `/listings/${listing}`, seller.token, { ...body, status: 'sold' })).status, 200);
      assert.equal((await request('GET', `/listings?q=${encodeURIComponent(body.title)}`, buyer.token)).data.listings.length, 0);
      assert.ok((await request('GET', '/listings?mine=true', seller.token)).data.listings.some(r => r.id === listing));
      assert.equal((await request('GET', '/listings?page=-1', buyer.token)).status, 400);
    });
    await t.test('seller reviews reject self-review and update without duplicates', async () => {
      const path = `/sellers/${seller.id}/reviews`;
      assert.equal((await request('PUT', path + '/me', seller.token, { rating: 5, content: 'Self' })).status, 400);
      assert.equal((await request('PUT', path + '/me', buyer.token, { rating: 6, content: 'Invalid' })).status, 400);
      assert.equal((await request('PUT', path + '/me', buyer.token, { rating: 4, content: 'Good' })).status, 200);
      assert.equal((await request('PUT', path + '/me', buyer.token, { rating: 5, content: 'Updated' })).status, 200);
      const reviews = (await request('GET', path, buyer.token)).data;
      assert.equal(reviews.count, 1); assert.equal(Number(reviews.average), 5); assert.equal(reviews.mine.content, 'Updated');
      assert.equal((await request('DELETE', path + '/me', buyer.token)).status, 204);
    });
    const admin = await account('admin');
    const expert = await account('expert');
    let connectionId;
    await t.test('connection recipient permissions, reciprocal uniqueness, follows and notifications', async () => {
      assert.equal((await request('POST','/community/connections',buyer.token,{user_id:buyer.id})).status,400);
      const sent=await request('POST','/community/connections',buyer.token,{user_id:seller.id});
      assert.equal(sent.status,201); connectionId=sent.data.id;
      assert.equal((await request('POST','/community/connections',seller.token,{user_id:buyer.id})).status,409);
      assert.equal((await request('PUT',`/community/connections/${connectionId}`,buyer.token,{action:'accept'})).status,403);
      assert.equal((await request('PUT',`/community/connections/${connectionId}`,seller.token,{action:'accept'})).status,200);
      assert.equal((await request('DELETE',`/community/connections/${connectionId}`,expert.token)).status,404);
      assert.equal((await request('PUT',`/community/follows/${seller.id}`,buyer.token,{})).status,200);
      const notifications=await request('GET','/community/notifications',seller.token);
      assert.ok(notifications.data.unread>=1);
      await request('PUT','/community/notifications/read',buyer.token,{id:notifications.data.notifications[0].id});
      assert.equal((await request('GET','/community/notifications',seller.token)).data.unread,notifications.data.unread);
      await request('PUT','/community/notifications/read',seller.token,{});
      assert.equal((await request('GET','/community/notifications',seller.token)).data.unread,0);
    });
    await t.test('help posts notify experts, saved/following filters and author deletion', async () => {
      const created=await request('POST','/posts',seller.token,{content:'Integration farming help',is_help_request:true});
      assert.equal(created.status,201);
      const postId=created.data.id;
      assert.ok((await request('GET','/community/notifications',expert.token)).data.notifications.some(n=>n.post_id===postId&&n.kind==='help_request'));
      const detail=await request('GET',`/posts/${postId}`,expert.token);
      assert.equal(detail.status,200);assert.equal(detail.data.id,postId);assert.equal(detail.data.is_help_request,1);
      assert.ok((await request('GET','/posts?following=true',buyer.token)).data.posts.some(p=>p.id===postId));
      assert.equal((await request('PUT',`/posts/${postId}/saved`,buyer.token,{})).status,200);
      assert.ok((await request('GET','/posts?saved=true',buyer.token)).data.posts.some(p=>p.id===postId));
      const comment=await request('POST',`/posts/${postId}/comments`,buyer.token,{content:'Question detail'});
      assert.equal(comment.status,201);
      assert.ok((await request('GET','/community/notifications',seller.token)).data.notifications.some(n=>n.post_id===postId&&n.kind==='comment'));
      assert.equal((await request('POST',`/posts/${postId}/comments`,buyer.token,{content:'Invalid parent',parent_comment_id:999999999})).status,404);
      assert.equal((await request('DELETE',`/comments/${comment.data.id}`,expert.token)).status,403);
      assert.equal((await request('DELETE',`/comments/${comment.data.id}`,seller.token)).status,204);
      assert.equal((await request('DELETE',`/posts/${postId}`,buyer.token)).status,404);
      assert.equal((await request('DELETE',`/posts/${postId}`,seller.token)).status,204);
    });
    await t.test('profile updates, reports and real role approval require the correct authority', async () => {
      assert.equal((await request('PUT','/users/me',buyer.token,{name:'Updated fixture',district:'Dhaka'})).status,200);
      assert.equal((await request('GET','/users/me',buyer.token)).data.name,'Updated fixture');
      assert.equal((await request('POST','/users/me/role-demo',buyer.token,{role:'seller'})).status,404);
      assert.equal((await request('POST','/users/me/role-request',buyer.token,{role:'seller'})).status,201);
      assert.equal((await request('GET','/admin/requests',buyer.token)).status,403);
      const requests=(await request('GET','/admin/requests',admin.token)).data.items;
      const roleRequest=requests.find(r=>r.user_id===buyer.id);
      assert.ok(roleRequest);
      assert.equal((await request('PUT',`/admin/requests/${roleRequest.id}`,admin.token,{status:'approved'})).status,200);
      assert.equal((await request('GET','/users/me',buyer.token)).data.role,'seller');
      assert.equal((await request('PUT',`/admin/requests/${roleRequest.id}`,admin.token,{status:'approved'})).status,409);
      assert.equal((await request('POST','/community/reports',buyer.token,{user_id:buyer.id,reason:'self'})).status,400);
      assert.equal((await request('POST','/community/reports',buyer.token,{user_id:seller.id,reason:'Fixture report'})).status,201);
      const report=(await request('GET','/admin/reports',admin.token)).data.items.find(r=>r.reporter_id===buyer.id);
      assert.equal((await request('PUT',`/admin/reports/${report.id}`,admin.token,{status:'dismissed'})).status,200);
      assert.equal((await request('PUT',`/admin/users/${admin.id}/ban`,admin.token,{banned:true})).status,403);
      assert.equal((await request('PUT',`/admin/users/${buyer.id}/ban`,admin.token,{banned:true})).status,200);
      assert.equal((await request('GET','/users/me',buyer.token)).status,403);
      assert.equal((await request('PUT',`/admin/users/${buyer.id}/ban`,admin.token,{banned:false})).status,200);
    });
    await t.test('messages require accepted connections and keep conversations private',async()=>{
      assert.equal((await request('POST',`/messages/${expert.id}`,buyer.token,{content:'Not connected'})).status,403);
      const sent=await request('POST',`/messages/${seller.id}`,buyer.token,{content:'Hello fixture'});
      assert.equal(sent.status,201);
      const received=await request('GET',`/messages/${buyer.id}`,seller.token);
      assert.ok(received.data.messages.some(m=>m.id===sent.data.id));
      assert.equal((await request('GET',`/messages/${buyer.id}`,expert.token)).data.messages.length,0);
      await request('PUT',`/messages/${buyer.id}/read`,seller.token,{through_id:sent.data.id});
      assert.equal((await request('GET','/messages',seller.token)).data.conversations.find(c=>c.id===buyer.id).unread,0);
      const after=await request('GET',`/messages/${seller.id}?after=${sent.data.id}`,buyer.token);
      assert.equal(after.data.messages.length,0);
      await request('DELETE',`/community/connections/${connectionId}`,buyer.token);
      assert.equal((await request('POST',`/messages/${seller.id}`,buyer.token,{content:'After disconnect'})).status,403);
      assert.ok((await request('GET',`/messages/${seller.id}`,buyer.token)).data.messages.length>0);
    });
    await t.test('public group membership, ownership, moderation and deletion cascades',async()=>{
      const created=await request('POST','/groups',buyer.token,{name:'Fixture group',description:'Farming group integration'});
      assert.equal(created.status,201);const groupId=created.data.id;
      assert.equal((await request('POST',`/groups/${groupId}/posts`,seller.token,{content:'Not a member'})).status,403);
      assert.equal((await request('PUT',`/groups/${groupId}/membership`,seller.token,{})).status,200);
      const post=await request('POST',`/groups/${groupId}/posts`,seller.token,{content:'Member post'});
      assert.equal(post.status,201);
      assert.equal((await request('PUT',`/groups/${groupId}`,seller.token,{name:'Hijack',description:'Bad'})).status,403);
      assert.equal((await request('DELETE',`/groups/${groupId}/posts/${post.data.id}`,expert.token)).status,403);
      assert.equal((await request('DELETE',`/groups/${groupId}/posts/${post.data.id}`,buyer.token)).status,204);
      assert.equal((await request('DELETE',`/groups/${groupId}/members/${seller.id}`,buyer.token)).status,204);
      assert.equal((await request('POST',`/groups/${groupId}/posts`,seller.token,{content:'Removed'})).status,403);
      assert.equal((await request('DELETE',`/groups/${groupId}/membership`,buyer.token)).status,409);
      assert.equal((await request('DELETE',`/groups/${groupId}`,buyer.token)).status,204);
      assert.equal((await request('GET',`/groups/${groupId}`,seller.token)).status,404);
    });
    await t.test('bans take effect for existing tokens', async () => {
      await pool.query('UPDATE users SET is_banned=1 WHERE id=?', [buyer.id]);
      assert.equal((await request('GET', '/listings', buyer.token)).status, 403);
      await pool.query('UPDATE users SET is_banned=0 WHERE id=?', [buyer.id]);
      assert.equal((await request('DELETE', `/listings/${listing}`, seller.token)).status, 204);
      assert.equal((await request('GET', `/listings/${listing}`, seller.token)).status, 404);
    });
  } finally {
    if (users.length) await pool.query('DELETE FROM users WHERE id IN (?)', [users]);
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    await pool.end();
  }
});
