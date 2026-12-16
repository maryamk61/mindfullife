import {db,page} from './supabase.js';
const $=id=>document.getElementById(id);
const selected=new URLSearchParams(location.search).get('package')||'letting-go';
const allowed=new Set(['letting-go','sleep','self-love']);
const message=t=>$('checkout-message').textContent=t;
async function load(){
 if(!allowed.has(selected)){ $('package-title').textContent='پکیج نامعتبر'; return; }
 const {data:s,error:se}=await db.auth.getSession();
 if(se){message('بررسی ورود انجام نشد. دوباره تلاش کن.');return;}
 if(!s.session){location.replace(page('login.html?purchase='+encodeURIComponent(selected)));return;}
 const {data:u,error:ue}=await db.auth.getUser();
 if(ue||!u.user){message('تأیید ورود انجام نشد. دوباره وارد شو.');return;}
 const {data,error}=await db.from('packages').select('title,price_toman').eq('id',selected).single();
 if(error||!data){$('package-title').textContent='دریافت پکیج انجام نشد';return;}
 $('package-title').textContent=data.title;
 $('package-price').textContent=Number(data.price_toman).toLocaleString('fa-IR')+' تومان';
 const {data:owned,error:oe}=await db.from('entitlements').select('package_id').eq('user_id',u.user.id).eq('package_id',selected).maybeSingle();
 if(oe){message('بررسی دسترسی انجام نشد.');return;}
 if(owned){message('این پکیج قبلاً برات فعال شده. از حساب من وارد جلسات شو.');return;}
 const {data:live,error:liveError}=await db.rpc('manual_checkout_enabled');
 if(liveError){message('بررسی وضعیت پرداخت انجام نشد.');return;}
 const {data:id,error:orderError}=await db.rpc(live?'create_manual_order':'create_test_manual_order',{p_package_id:selected});
 if(orderError||!id){message('ثبت سفارش فعلاً فقط برای حساب آزمایشی مجاز است. هیچ مبلغی واریز نکن.');return;}
 const {data:order,error:readError}=await db.from('orders').select('order_number,amount_toman,status').eq('id',id).eq('user_id',u.user.id).single();
 if(readError||!order){message('دریافت شماره سفارش انجام نشد.');return;}
 $('order-id').textContent=String(order.order_number);
 $('package-price').textContent=Number(order.amount_toman).toLocaleString('fa-IR')+' تومان';
 if(!live){
 const {data:preview,error:pe}=await db.rpc('get_test_checkout_contact',{p_order_id:id});
 const contact=preview?.[0]?.whatsapp;
 const copySample=async(value)=>{try{await navigator.clipboard.writeText(value);message('کپی شد. این سفارش آزمایشی است؛ هیچ مبلغی واریز نکن.');}catch{message('کپی خودکار انجام نشد. شماره را دستی کپی کن.');}};
 $('copy-card').disabled=false;$('copy-card').onclick=()=>copySample('6037997512345678');
 if(!pe&&typeof contact==='string'&&/^[1-9]\d{7,14}$/.test(contact)){
 const phone=contact.startsWith('98')?'0'+contact.slice(2):'+'+contact;
 $('whatsapp-number').textContent=phone;
 $('copy-phone').disabled=false;$('copy-phone').onclick=()=>copySample(phone);
 $('send-receipt').disabled=false;$('send-receipt').onclick=()=>window.open('https://wa.me/'+contact,'_blank','noopener,noreferrer');
 message('سفارش آزمایشی ثبت شد. شماره کارت نمونه است. هیچ مبلغی واریز نکن.');
 }else{message('سفارش آزمایشی ثبت شد. شماره واتساپ هنوز برای تست در دسترس نیست. هیچ مبلغی واریز نکن.');}
 return;
 }
 const {data:details,error:de}=await db.rpc('get_manual_payment_details',{p_order_id:id});
 const d=details?.[0];
 if(de||!d||!/^\d{16}$/.test(d.card_number)||!/^[1-9]\d{7,14}$/.test(d.whatsapp)){message('اطلاعات پرداخت در دسترس نیست. هیچ مبلغی واریز نکن.');return;}
 $('card-number').textContent=d.card_number.match(/.{4}/g).join(' - ');
 $('bank-name').textContent=d.bank_name;
 $('cardholder').textContent=d.cardholder;
 const phone=d.whatsapp.startsWith('98')?'0'+d.whatsapp.slice(2):'+'+d.whatsapp;
 $('whatsapp-number').textContent=phone;
 $('card-label').textContent='شماره کارت مقصد:';
 const copy=async(value)=>{try{await navigator.clipboard.writeText(value);message('کپی شد.');}catch{message('کپی خودکار انجام نشد. شماره را دستی کپی کن.');}};
 $('copy-card').onclick=()=>copy(d.card_number);
 $('copy-phone').onclick=()=>copy(phone);
 $('send-receipt').onclick=()=>window.open('https://wa.me/'+d.whatsapp,'_blank','noopener,noreferrer');
 for(const key of ['copy-card','copy-phone','send-receipt'])$(key).disabled=false;
 $('preview-notice').hidden=true;
 message('بعد از واریز، تصویر رسید و شماره سفارش رو در واتساپ ارسال کن.');
}
load().catch(()=>message('ارتباط با سرویس برقرار نشد. دوباره تلاش کن.'));
