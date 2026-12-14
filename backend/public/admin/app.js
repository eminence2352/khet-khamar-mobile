'use strict';
let token=null, refreshToken=null, section='users', page=1, hasMore=false, busy=false;
const $=id=>document.getElementById(id);
const sections=['users','requests','reports','posts','comments','listings','news','community_groups','group_posts'];
function message(value){ $('status').textContent=value; }
async function api(path,method='GET',body,retry=true){
  const response=await fetch('/api'+path,{method,headers:{'Content-Type':'application/json',...(token?{Authorization:`Bearer ${token}`}:{})},...(body?{body:JSON.stringify(body)}:{})});
  const data=response.status===204?null:await response.json();
  if(response.status===401&&refreshToken&&retry){
    const refreshed=await api('/auth/refresh','POST',{refreshToken},false); token=refreshed.accessToken; return api(path,method,body,false);
  }
  if(!response.ok) throw new Error(data?.error||'Request failed');
  return data;
}
function button(label,action){const b=document.createElement('button');b.textContent=label;b.onclick=()=>perform(action);return b;}
async function perform(action){if(busy)return;busy=true;document.querySelectorAll('button').forEach(b=>b.disabled=true);message('');try{await action();}catch(e){message(e.message);}finally{busy=false;document.querySelectorAll('button').forEach(b=>b.disabled=false);$('previous').disabled=page===1;$('next').disabled=!hasMore;}}
function signedOut(){token=null;refreshToken=null;$('login').hidden=false;$('dashboard').hidden=true;$('logout').hidden=true;$('rows').replaceChildren();}
$('logout').onclick=signedOut;
$('login').onsubmit=e=>{e.preventDefault();perform(async()=>{
  const values=Object.fromEntries(new FormData(e.target));
  const data=await api('/auth/login','POST',values,false);
  if(data.user.role!=='admin')throw new Error('This account does not have administrator access');
  token=data.accessToken;refreshToken=data.refreshToken;e.target.reset();$('login').hidden=true;$('dashboard').hidden=false;$('logout').hidden=false;await load();
});};
for(const name of sections){const b=button(name[0].toUpperCase()+name.slice(1),async()=>{section=name;page=1;await load();});b.dataset.section=name;$('tabs').append(b);}
$('refresh').onclick=()=>perform(async()=>{page=1;await load();});
$('search').onkeydown=e=>{if(e.key==='Enter')$('refresh').click();};
$('previous').onclick=()=>perform(async()=>{if(page>1)page--;await load();});
$('next').onclick=()=>perform(async()=>{if(hasMore)page++;await load();});
async function load(){
  const path=sections.slice(0,3).includes(section)?`/admin/${section}`:`/admin/content/${section}`;
  const data=await api(`${path}?page=${page}&q=${encodeURIComponent($('search').value)}`);
  hasMore=data.hasMore;$('rows').replaceChildren();$('page').textContent=`Page ${page}`;
  $('search').hidden=section!=='users';$('news-form').hidden=section!=='news';
  document.querySelectorAll('[data-section]').forEach(b=>b.classList.toggle('active',b.dataset.section===section));
  if(!data.items.length){const empty=document.createElement('p');empty.textContent='No items found.';$('rows').append(empty);}
  for(const row of data.items){
    const card=document.createElement('article'), title=document.createElement('h2'), detail=document.createElement('p'), actions=document.createElement('div');actions.className='actions';
    if(section==='users'){
      title.textContent=`${row.name} (#${row.id})`;detail.textContent=`${row.email} • ${row.role} • ${row.is_banned?'Banned':'Active'}`;
      if(row.role!=='admin')actions.append(button(row.is_banned?'Unban':'Ban',async()=>{if(!confirm(`${row.is_banned?'Unban':'Ban'} ${row.name}?`))return;await api(`/admin/users/${row.id}/ban`,'PUT',{banned:!row.is_banned});await load();}));
    }else if(section==='requests'){
      title.textContent=`${row.name}: ${row.requested_role}`;detail.textContent=`${row.email} • ${row.status}`;
      if(row.status==='pending')for(const status of ['approved','rejected'])actions.append(button(status==='approved'?'Approve':'Reject',async()=>{await api(`/admin/requests/${row.id}`,'PUT',{status});await load();}));
    }else if(section==='reports'){
      title.textContent=`Report on ${row.reported_name} (#${row.reported_user_id})`;detail.textContent=`By ${row.reporter_name} • ${row.status}\n${row.reason}`;
      if(row.status==='pending')for(const status of ['resolved','dismissed'])actions.append(button(status,async()=>{await api(`/admin/reports/${row.id}`,'PUT',{status});await load();}));
    }else{
      title.textContent=`${section} #${row.id}`;detail.textContent=row.text;
      actions.append(button('Delete',async()=>{if(!confirm(`Permanently delete ${section} #${row.id}?`))return;await api(`/admin/content/${section}/${row.id}`,'DELETE');await load();}));
    }
    card.append(title,detail,actions);$('rows').append(card);
  }
}
$('news-form').onsubmit=e=>{e.preventDefault();perform(async()=>{await api('/admin/news','POST',Object.fromEntries(new FormData(e.target)));e.target.reset();await load();message('Published');});};
