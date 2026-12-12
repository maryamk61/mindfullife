// Preview only. No live payment, order creation, or WhatsApp destination.
import {db} from './supabase.js';
const $=id=>document.getElementById(id);
const selected=new URLSearchParams(location.search).get('package')||'letting-go';
const allowed=new Set(['letting-go','sleep','self-love']);
async function load(){
 if(!allowed.has(selected)){ $('package-title').textContent='پکیج نامعتبر'; $('package-price').textContent='—'; return; }
 const {data,error}=await db.from('packages').select('title,price_toman').eq('id',selected).single();
 if(error||!data){ $('package-title').textContent='دریافت پکیج انجام نشد'; $('package-price').textContent='—'; return; }
 $('package-title').textContent=data.title;
 $('package-price').textContent=Number(data.price_toman).toLocaleString('fa-IR')+' تومان';
}
load().catch(()=>{$('package-title').textContent='ارتباط با دیتابیس برقرار نشد';$('package-price').textContent='—';});
