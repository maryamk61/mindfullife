import { db, page } from './supabase.js';
const $=id=>document.getElementById(id);
const msg=(t,kind='info')=>{const el=$('message');el.dataset.kind=kind;el.textContent=t;if(t)el.scrollIntoView({block:'nearest'});};
const requested=new URLSearchParams(location.search).get('purchase');
const purchase=['letting-go','sleep','self-love'].includes(requested)?requested:null;
// Preserve the purchase intent across allowed account.html OAuth redirects.
if(purchase)sessionStorage.setItem('mindful-purchase',purchase);
else sessionStorage.removeItem('mindful-purchase');
let mode='login';
function setMode(next){mode=next;$('login-tab').setAttribute('aria-pressed',String(next==='login'));$('signup-tab').setAttribute('aria-pressed',String(next==='signup'));$('submit').textContent=next==='login'?'ورود':'ثبت‌نام';$('password').autocomplete=next==='login'?'current-password':'new-password';$('forgot').hidden=next==='signup';$('switch-copy').firstChild.textContent=next==='login'?'هنوز حساب کاربری نداری؟ ':'از قبل حساب داری؟ ';$('switch-mode').textContent=next==='login'?'ثبت‌نام کن':'وارد شو';msg('');}
function errorText(e){const code=e?.code; if(code==='over_email_send_rate_limit'||code==='over_request_rate_limit'||e?.status===429)return 'تعداد درخواست‌ها زیاد بوده. کمی بعد دوباره امتحان کن.';if(code==='email_address_invalid'||code==='validation_failed')return 'آدرس ایمیلت رو بررسی کن.';if(code==='invalid_credentials')return 'ایمیل یا رمز عبور درست نیست.';if(code==='email_not_confirmed')return 'اول لینک تأیید ایمیلت رو باز کن.';if(e?.name==='AuthRetryableFetchError'||e instanceof TypeError)return 'ارتباط با سرویس ورود برقرار نشد. اتصال اینترنت رو بررسی کن.';return 'عملیات انجام نشد. لطفاً دوباره تلاش کن.'+(typeof code==='string'&&/^[a-zA-Z0-9_-]{1,80}$/.test(code)?' (کد خطا: '+code+')':'');}
async function run(fn){const buttons=[...document.querySelectorAll('button')];buttons.forEach(b=>b.disabled=true);msg('لطفاً کمی صبر کن…');try{await fn();}catch(e){msg(errorText(e),'error');}finally{buttons.forEach(b=>b.disabled=false);}}
$('switch-mode').onclick=()=>setMode(mode==='login'?'signup':'login');
$('login-tab').onclick=()=>setMode('login');$('signup-tab').onclick=()=>setMode('signup');
$('form').onsubmit=e=>{e.preventDefault();run(async()=>{const email=$('email').value.trim(),password=$('password').value;const result=mode==='login'?await db.auth.signInWithPassword({email,password}):await db.auth.signUp({email,password,options:{emailRedirectTo:page('account.html')}});if(result.error)throw result.error;if(result.data.session)location.replace(page('account.html'));else msg('درخواست ثبت‌نام ثبت شد. برای تکمیل ثبت‌نام، ایمیلت رو بررسی کن و روی لینک تأیید بزن. پوشه اسپم رو هم چک کن.','success');});};
$('google').onclick=()=>run(async()=>{const {error}=await db.auth.signInWithOAuth({provider:'google',options:{redirectTo:page('account.html')}});if(error)throw error;});
$('forgot').onclick=()=>run(async()=>{const email=$('email');if(!email.reportValidity()){msg('لطفاً ایمیلت رو وارد کن.','error');return;}const {error}=await db.auth.resetPasswordForEmail(email.value.trim(),{redirectTo:page('reset-password.html')});if(error)throw error;msg('درخواست بازیابی رمز ثبت شد. برای دریافت لینک تغییر رمز، صندوق ورودی و پوشه اسپم رو چک کن.','success');});
db.auth.getSession().then(({data})=>{if(data.session)location.replace(page('account.html'));}).catch(()=>msg('اتصال به سرویس ورود برقرار نشد.'));
