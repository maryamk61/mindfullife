import {db,page} from './supabase.js';
const $=id=>document.getElementById(id), audio=$('audio');
const key=new URLSearchParams(location.search).get('package')||'letting-go';
let cfg=null;
const fa=n=>Number(n).toLocaleString('fa-IR',{useGrouping:false});
const format=s=>Number.isFinite(s)&&s>=0?String(Math.floor(s/60)).padStart(2,'0')+':'+String(Math.floor(s%60)).padStart(2,'0'):'--:--';
const playerMsg=t=>$('player-message').textContent=t;
const msg=t=>$('message').textContent=t;
const bucket=db.storage.from('meditation-audio');
const pathFor=i=>key+'/day-'+String(i+1).padStart(2,'0')+'.mp3';
const days=Array.from({length:60},(_,i)=>fa(i+1));
let user=null,completed=new Set(),available=new Set(),durations=new Map(),selected=-1,loaded=false,request=0,progressBusy=false,activeURLExpiry=0;
function el(tag,cls,text){const e=document.createElement(tag);if(cls)e.className=cls;if(text!==undefined)e.textContent=text;return e;}
function updateProgress(){const total=cfg.titles.length,n=completed.size;$('progress').max=total;$('progress').value=n;$('progress-label').textContent=fa(n)+' جلسه از '+fa(total)+' جلسه انجام شده';$('percent').textContent=fa(Math.round(n*100/total))+'٪';}
function renderRows(){
 $('sessions').replaceChildren();
 cfg.titles.forEach((title,i)=>{
  const row=el('div','med-session'+(i===selected?' active':''));
  const select=el('button','session-select');select.type='button';select.setAttribute('aria-pressed',String(i===selected));select.append(el('span','day-pill',(key==='sleep'?'شب ':'روز ')+days[i]),el('span','session-name',title));select.onclick=()=>selectSession(i,true);
  const check=el('span','session-check');if(completed.has(i+1)){check.setAttribute('role','img');check.setAttribute('aria-label','جلسه انجام شده');check.innerHTML='<svg width="30" height="30" viewBox="6 6 38 38" fill="none" aria-hidden="true" focusable="false"><path d="M16 25l6 6 12-14" stroke="currentColor" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"/></svg>';}else check.setAttribute('aria-hidden','true');
  const duration=el('span','session-duration',format(durations.get(i)));
  const download=el('button','session-download');download.type='button';download.setAttribute('aria-label','دانلود '+title);download.disabled=!available.has(i);download.innerHTML='<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3v12m-5-5 5 5 5-5M4 16v4h16v-4"/></svg>';download.onclick=()=>downloadSession(i);
  row.append(select,check,duration,download);$('sessions').append(row);
 });
}
function controls(){ $('play').disabled=!loaded;$('seek').disabled=!loaded||!Number.isFinite(audio.duration);$('repeat').disabled=!loaded;$('speed').disabled=!loaded;$('previous').disabled=selected<=0;$('next').disabled=selected<0||selected>=cfg.titles.length-1; }
function updateClock(){ $('elapsed').textContent=format(audio.currentTime);$('duration').textContent=format(audio.duration);$('seek').value=Number.isFinite(audio.duration)&&audio.duration>0?String(audio.currentTime/audio.duration*100):'0';controls(); }
async function selectSession(i,autoplay=false){
 if(!user||i<0||i>=cfg.titles.length)return;
 const token=++request;audio.pause();audio.removeAttribute('src');audio.load();loaded=false;activeURLExpiry=0;selected=i;$('now-playing').textContent=(key==='sleep'?'شب ':'روز ')+days[i]+' — '+cfg.titles[i];$('play').innerHTML='<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M8 5.5v13l11-6.5Z" fill="currentColor" stroke="none"/></svg>';$('play').setAttribute('aria-label','پخش');$('elapsed').textContent='00:00';$('duration').textContent='--:--';$('seek').value='0';renderRows();controls();
 if(!available.has(i)){playerMsg('فایل صوتی این جلسه هنوز اضافه نشده.');return;}
 playerMsg('در حال آماده‌سازی صوت…');
 try{const {data,error}=await bucket.createSignedUrl(pathFor(i),3600);if(token!==request)return;if(error||!data?.signedUrl)throw error||Error('No URL');audio.src=data.signedUrl;activeURLExpiry=Date.now()+3500000;loaded=true;controls();playerMsg('');if(autoplay)await audio.play();}
 catch{if(token===request)playerMsg('پخش جلسه انجام نشد. دوباره امتحان کن.');}
}
async function downloadSession(i){if(!user||!available.has(i))return;try{const {data,error}=await bucket.createSignedUrl(pathFor(i),120,{download:true});if(error||!data?.signedUrl)throw error||Error('No URL');const a=el('a');a.href=data.signedUrl;a.rel='noopener noreferrer';a.click();}catch{playerMsg('دانلود انجام نشد. دوباره امتحان کن.');}}
audio.addEventListener('loadedmetadata',()=>{if(selected>=0&&Number.isFinite(audio.duration)){durations.set(selected,audio.duration);renderRows();}updateClock();});
audio.addEventListener('timeupdate',updateClock);
audio.addEventListener('play',()=>{$('play').innerHTML='<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M8 6v12M16 6v12" stroke-width="4"/></svg>';$('play').setAttribute('aria-label','توقف');});
audio.addEventListener('pause',()=>{$('play').innerHTML='<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M8 5.5v13l11-6.5Z" fill="currentColor" stroke="none"/></svg>';$('play').setAttribute('aria-label','پخش');});
audio.addEventListener('error',()=>{if(loaded)playerMsg('فایل صوتی قابل پخش نیست. دوباره جلسه رو انتخاب کن.');});
audio.addEventListener('ended',async()=>{if(!user||selected<0||progressBusy)return;const n=selected+1;if(completed.has(n))return;progressBusy=true;try{const {error}=await db.from('session_progress').insert({package_id:key,session_number:n});if(error&&error.code!=='23505')throw error;completed.add(n);updateProgress();renderRows();}catch{playerMsg('پیشرفت ذخیره نشد. جلسه را دوباره پخش کن.');}finally{progressBusy=false;}});
$('play').onclick=async()=>{if(!loaded)return;try{if(!audio.paused){audio.pause();return;}if(Date.now()>activeURLExpiry){const at=audio.currentTime,i=selected;await selectSession(i,false);if(selected!==i||!loaded)return;audio.currentTime=at;}await audio.play();}catch{playerMsg('پخش انجام نشد. دوباره تلاش کن.');}};
$('seek').oninput=()=>{if(Number.isFinite(audio.duration))audio.currentTime=Number($('seek').value)/100*audio.duration;};
$('previous').onclick=()=>selectSession(selected-1,true);$('next').onclick=()=>selectSession(selected+1,true);
$('repeat').onclick=()=>{audio.loop=!audio.loop;$('repeat').setAttribute('aria-pressed',String(audio.loop));};
$('speed').onclick=()=>{const rates=[1,1.25,1.5,0.75];audio.playbackRate=rates[(rates.indexOf(audio.playbackRate)+1)%rates.length];$('speed').textContent=audio.playbackRate+'×';};
$('logout').onclick=async()=>{audio.pause();const {error}=await db.auth.signOut();if(error){msg('خروج انجام نشد.');return;}location.replace(page('login.html'));};
async function init(){
 if(!/^[a-z0-9-]{1,80}$/.test(key)){msg('پکیج نامعتبر است.');return;}
 const {data,error}=await db.auth.getUser();if(error||!data.user){msg('برای مشاهده جلسات وارد حساب شو.');$('login-again').hidden=false;return;}
 user=data.user;const name=user.user_metadata?.full_name||user.user_metadata?.name;$('user-name').textContent=typeof name==='string'&&name.trim()?name.trim().split(/\s+/)[0]:'حساب من';$('user-menu').hidden=false;
 const {data:ent,error:ee}=await db.from('entitlements').select('package_id').eq('user_id',user.id).eq('package_id',key).maybeSingle();
 if(ee){msg('بررسی مجوز پکیج انجام نشد.');return;}if(!ent){msg('این پکیج هنوز برات فعال نشده.');return;}
 const {data:pkg,error:pkgError}=await db.from('packages').select('title,sessions,cover_path').eq('id',key).single();
 if(pkgError||!Array.isArray(pkg?.sessions)||!pkg.sessions.length){msg('دریافت جلسات انجام نشد.');return;}
 cfg={title:pkg.title,titles:pkg.sessions.map(s=>s.title)};if(pkg.cover_path)document.querySelector('.med-cover').src=db.storage.from('package-covers').getPublicUrl(pkg.cover_path).data.publicUrl;$('course-title').textContent='پکیج '+cfg.title;
 const [p,f]=await Promise.all([db.from('session_progress').select('session_number').eq('user_id',user.id).eq('package_id',key),bucket.list(key,{limit:100})]);
 if(p.error){msg('دریافت پیشرفت جلسات انجام نشد.');return;}
 completed=new Set((p.data||[]).map(x=>x.session_number).filter(n=>n>=1&&n<=cfg.titles.length));
 if(!f.error){const names=new Set((f.data||[]).map(x=>x.name));if(names.has('exercise.pdf')){$('exercise-download').hidden=false;$('exercise-download').onclick=async()=>{try{const {data,error}=await bucket.createSignedUrl(key+'/exercise.pdf',120,{download:true});if(error||!data?.signedUrl)throw error||Error('missing');const a=el('a');a.href=data.signedUrl;a.click();}catch{msg('دانلود فایل تمرین انجام نشد.');}};}cfg.titles.forEach((_,i)=>{if(names.has(pathFor(i).split('/').pop()))available.add(i);});}
 $('content').hidden=false;$('course-progress').hidden=false;updateProgress();msg(f.error?'دریافت فایل‌های صوتی انجام نشد. تنظیمات Storage را بررسی کن.':'');
 const first=cfg.titles.findIndex((_,i)=>!completed.has(i+1));await selectSession(first<0?0:first,false);
}
init().catch(()=>msg('ارتباط با سرویس برقرار نشد.'));
