import { db, page } from './supabase.js';
const $=id=>document.getElementById(id);
const msg=t=>{$('message').textContent=t;};
let mode='login';
function setMode(next){mode=next;$('login-tab').setAttribute('aria-pressed',String(next==='login'));$('signup-tab').setAttribute('aria-pressed',String(next==='signup'));$('submit').textContent=next==='login'?'ورود':'ثبت‌نام';$('password').autocomplete=next==='login'?'current-password':'new-password';$('forgot').hidden=next==='signup';$('switch-copy').firstChild.textContent=next==='login'?'هنوز حساب کاربری نداری؟ ':'از قبل حساب داری؟ ';$('switch-mode').textContent=next==='login'?'ثبت‌نام کن':'وارد شو';msg('');}
async function run(fn){const buttons=[...document.querySelectorAll('button')];buttons.forEach(b=>b.disabled=true);try{await fn();}catch(e){msg('عملیات انجام نشد. لطفاً اطلاعات یا اتصال اینترنت را بررسی کن و دوباره تلاش کن.');}finally{buttons.forEach(b=>b.disabled=false);}}
$('switch-mode').onclick=()=>setMode(mode==='login'?'signup':'login');
$('login-tab').onclick=()=>setMode('login');$('signup-tab').onclick=()=>setMode('signup');
$('form').onsubmit=e=>{e.preventDefault();run(async()=>{const email=$('email').value.trim(),password=$('password').value;const result=mode==='login'?await db.auth.signInWithPassword({email,password}):await db.auth.signUp({email,password,options:{emailRedirectTo:page('account.html')}});if(result.error)throw result.error;if(result.data.session)location.replace(page('account.html'));else msg('اگر ثبت‌نام موفق باشد، لینک تأیید به ایمیلت ارسال می‌شود. صندوق ورودی و اسپم را بررسی کن.');});};
$('google').onclick=()=>run(async()=>{const {error}=await db.auth.signInWithOAuth({provider:'google',options:{redirectTo:page('account.html')}});if(error)throw error;});
$('forgot').onclick=()=>run(async()=>{const email=$('email');if(!email.reportValidity())return;const {error}=await db.auth.resetPasswordForEmail(email.value.trim(),{redirectTo:page('reset-password.html')});if(error)throw error;msg('اگر حسابی با این ایمیل وجود داشته باشد، لینک بازیابی ارسال می‌شود.');});
db.auth.getSession().then(({data})=>{if(data.session)location.replace(page('account.html'));}).catch(()=>msg('اتصال به سرویس ورود برقرار نشد.'));
