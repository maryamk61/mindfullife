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
 const {data:id,error:orderError}=await db.rpc('create_test_manual_order',{p_package_id:selected});
 if(orderError||!id){message('ثبت سفارش فعلاً فقط برای حساب آزمایشی مجاز است. هیچ مبلغی واریز نکن.');return;}
 const {data:order,error:readError}=await db.from('orders').select('order_number,amount_toman,status').eq('id',id).eq('user_id',u.user.id).single();
 if(readError||!order){message('دریافت شماره سفارش انجام نشد.');return;}
 $('order-id').textContent=String(order.order_number);
 $('package-price').textContent=Number(order.amount_toman).toLocaleString('fa-IR')+' تومان';
 message('سفارش آزمایشی ثبت شد. لطفاً هیچ مبلغی واریز نکن.');
}
load().catch(()=>message('ارتباط با سرویس برقرار نشد. دوباره تلاش کن.'));
