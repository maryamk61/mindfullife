import {db} from './supabase.js';
const grid=document.querySelector('.package-grid');
const el=(tag,cls,t)=>{const e=document.createElement(tag);if(cls)e.className=cls;if(t!==undefined)e.textContent=t;return e;};
const fa=n=>Number(n).toLocaleString('fa-IR');
const theme=p=>['sea','rose','cream','lavender'].includes(p.theme)?' package-card--'+p.theme:'';
function list(items){const ul=el('ul','package-list');for(const f of items||[])ul.append(el('li','',f));return ul;}
function price(p){const e=el('p','price');e.append(el('strong','',fa(p.price_toman)),document.createTextNode(' تومان'));return e;}
function card(p){
 const c=el('article','package-card'+theme(p)),top=el('div','package-top');top.append(el('span','card-label',p.card_label));if(p.cover_path){const img=el('img','catalog-cover');img.src=db.storage.from('package-covers').getPublicUrl(p.cover_path).data.publicUrl;img.alt='';img.loading='lazy';c.append(img);}c.append(top,el('h3','',p.title),el('p','package-desc',p.description),list(p.features));
 const footer=el('div','package-footer'),b=el('button','button button-light','مشاهده پکیج ←');b.type='button';b.onclick=()=>details(p);footer.append(price(p),b);c.append(footer);return c;
}
function details(p){
 const d=el('dialog','modal'),inner=el('div','modal-inner'),close=el('button','modal-close','×');close.type='button';close.setAttribute('aria-label','بستن');d.setAttribute('aria-label',p.title);inner.append(close,el('p','card-label',p.card_label),el('h3','',p.title),el('p','modal-intro',p.description));
 const ol=el('ol','day-list');(p.sessions||[]).forEach((s,i)=>{const li=el('li'),body=el('div');body.append(el('h4','',s.title),el('p','',s.description));li.append(el('span','day-num',(p.id==='sleep'?'شب ':'روز ')+fa(i+1)),body);ol.append(li);});inner.append(ol);
 const footer=el('div','modal-footer'),a=el('a','button','خرید پکیج ←');a.href='checkout.html?package='+encodeURIComponent(p.id);footer.append(price(p),a);inner.append(footer);d.append(inner);document.body.append(d);close.onclick=()=>d.close();d.onclick=e=>{if(e.target===d)d.close();};d.addEventListener('close',()=>d.remove(),{once:true});d.showModal();
}
async function load(){const {data,error}=await db.rpc('list_catalog');if(error)throw error;grid.replaceChildren(...(data||[]).map(card));if(!data?.length)grid.append(el('p','','فعلاً پکیجی برای نمایش وجود ندارد.'));}
load().catch(()=>{grid.replaceChildren(el('p','','دریافت پکیج‌ها انجام نشد. صفحه را دوباره تازه‌سازی کن.'));});
