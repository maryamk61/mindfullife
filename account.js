import { db,page } from './supabase.js';
const $=id=>document.getElementById(id);
const message=t=>$('message').textContent=t;
const params=new URLSearchParams(location.search);
const hash=new URLSearchParams(location.hash.slice(1));
const code=params.get('error_code')||hash.get('error_code')||params.get('error')||hash.get('error');
const safeCode=value=>/^[a-zA-Z0-9_-]{1,80}$/.test(value||'')?value:'unknown';
async function init(){
  message('در حال بررسی ورود…');
  if(code){message('ورود تکمیل نشد. کد خطا: '+safeCode(code));return;}
  const {data:sessionData,error:sessionError}=await db.auth.getSession();
  if(sessionError){message('نشست ورود دریافت نشد. کد خطا: '+safeCode(sessionError.code||sessionError.name));return;}
  if(!sessionData.session){message('نشست ورود ایجاد نشده است. لطفاً دوباره از صفحه ورود تلاش کن.');return;}
  const {data,error}=await db.auth.getUser();
  if(error||!data.user){message('تأیید حساب انجام نشد. کد خطا: '+safeCode(error?.code||error?.name));return;}
  $('email-display').textContent=data.user.email||'';
  const {data:rows,error:err}=await db.from('entitlements').select('package_id,packages(title)').eq('user_id',data.user.id);
  if(err){message('ورود موفق بود، اما دریافت دوره‌ها انجام نشد.');return;}
  message(rows.length?'دوره‌های فعال شما (پخش جلسات در مرحله بعد اضافه می‌شود).':'هنوز پکیجی برای شما فعال نشده است.');
  for(const row of rows){const item=document.createElement('div');item.className='course';item.textContent=row.packages?.title||row.package_id;$('courses').append(item);}
}
$('logout').onclick=async()=>{const {error}=await db.auth.signOut();if(error){message('خروج انجام نشد. دوباره تلاش کن.');return;}location.replace(page('login.html'));};
init().catch(()=>message('اتصال برقرار نشد. اینترنت را بررسی کن.'));
