import {db,page} from './supabase.js';
const $=id=>document.getElementById(id);
const fa=n=>Number(n).toLocaleString('fa-IR');
const labels={pending:'در انتظار تأیید',approved:'پرداخت تأیید شده',rejected:'پرداخت رد شده'};
let orders=[], current=0, selected=null, approve=false, busy=false;
const size=10;
function status(t){$('message').textContent=t;}
function el(tag,text,cls){const e=document.createElement(tag);if(text!==undefined)e.textContent=text;if(cls)e.className=cls;return e;}
function cell(row,text,dir){const td=el('td',text);if(dir)td.dir=dir;row.append(td);return td;}
function render(){
 const q=$('search').value.trim().toLowerCase().replace(/[۰-۹]/g,x=>String('۰۱۲۳۴۵۶۷۸۹'.indexOf(x))).replace(/[٠-٩]/g,x=>String('٠١٢٣٤٥٦٧٨٩'.indexOf(x))), filter=$('filter').value;
 const filtered=orders.filter(o=>(!filter||o.status===filter)&&(!q||[o.order_number,o.customer_email,o.package_title].some(v=>String(v||'').toLowerCase().includes(q))));
 current=Math.max(0,Math.min(current,Math.ceil(filtered.length/size)-1));$('rows').replaceChildren();
 for(const o of filtered.slice(current*size,(current+1)*size)){
  const tr=el('tr');cell(tr,String(o.order_number),'ltr');cell(tr,o.package_title);cell(tr,o.customer_email||'—','ltr');cell(tr,new Date(o.created_at).toLocaleString('fa-IR',{timeZone:'Asia/Tehran'}));cell(tr,fa(o.amount_toman));
  const st=cell(tr,'');st.append(el('span',labels[o.status]||'نامشخص','order-pill '+o.status));const actions=cell(tr,'');
  if(o.status==='pending'){for(const yes of [true,false]){const b=el('button',yes?'تأیید پرداخت':'رد پرداخت',yes?'approve':'reject');b.type='button';b.onclick=()=>openReview(o,yes);actions.append(b);}}else actions.textContent='—';
  $('rows').append(tr);
 }
 $('empty').hidden=!!filtered.length;$('count').textContent=filtered.length?'نمایش '+fa(current*size+1)+' تا '+fa(Math.min((current+1)*size,filtered.length))+' از '+fa(filtered.length)+' سفارش':'۰ سفارش';
 $('prev').disabled=current===0;$('next').disabled=(current+1)*size>=filtered.length;
}
async function refresh(){
 $('refresh').disabled=true;
 try{const {data,error}=await db.rpc('list_manual_orders_numbered');if(error)throw error;orders=data||[];$('total').textContent=fa(orders.length);$('pending').textContent=fa(orders.filter(o=>o.status==='pending').length);const approved=orders.filter(o=>o.status==='approved');$('approved').textContent=fa(approved.length);$('sales').textContent=fa(approved.reduce((s,o)=>s+Number(o.amount_toman),0))+' تومان';render();$('admin-content').hidden=false;$('user-menu').hidden=false;status('');}
 catch{orders=[];$('rows').replaceChildren();$('admin-content').hidden=true;status('دسترسی مدیریت تأیید نشد یا دریافت سفارش‌ها انجام نشد.');$('login').hidden=false;}
 finally{$('refresh').disabled=false;}
}
function openReview(o,yes){selected=o;approve=yes;$('review-title').textContent=yes?'تأیید پرداخت':'رد پرداخت';$('review-details').textContent='سفارش '+String(o.order_number)+' — '+o.package_title+' — '+fa(o.amount_toman)+' تومان — '+(o.customer_email||'');$('approval-fields').hidden=!yes;$('bank-reference').required=yes;$('verified').required=yes;$('bank-reference').value='';$('verified').checked=false;$('review-error').textContent='';$('confirm').className=yes?'approve':'reject';$('review').showModal();}
$('review-form').onsubmit=async e=>{e.preventDefault();if(!selected||busy)return;const reference=$('bank-reference').value.trim();if(approve&&(!reference||!$('verified').checked)){ $('review-error').textContent='شماره پیگیری و تأیید بررسی بانکی لازم است.';return;}busy=true;$('confirm').disabled=true;$('cancel').disabled=true;try{const {error}=await db.rpc('review_manual_order',{p_order_id:selected.order_id,p_approve:approve,p_bank_reference:approve?reference:null});if(error)throw error;$('review').close();selected=null;await refresh();if(!$('admin-content').hidden)status('تصمیم سفارش ثبت شد.');}catch{$('review-error').textContent='ثبت تصمیم انجام نشد. وضعیت سفارش یا شماره پیگیری را بررسی کن.';}finally{busy=false;$('confirm').disabled=false;$('cancel').disabled=false;}};
$('review').addEventListener('cancel',e=>{if(busy)e.preventDefault();});$('cancel').onclick=()=>{if(!busy)$('review').close();};
$('search').oninput=$('filter').onchange=()=>{current=0;render();};$('prev').onclick=()=>{current--;render();};$('next').onclick=()=>{current++;render();};$('refresh').onclick=refresh;
$('logout').onclick=async()=>{const {error}=await db.auth.signOut();if(error){status('خروج انجام نشد.');return;}orders=[];$('rows').replaceChildren();location.replace(page('login.html'));};
async function init(){const {data,error}=await db.auth.getUser();if(error||!data.user){status('برای ورود به پنل مدیریت، وارد حساب مدیر شو.');$('login').hidden=false;return;}await refresh();}
init().catch(()=>{status('ارتباط با سرویس ورود برقرار نشد.');$('login').hidden=false;});
