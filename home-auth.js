import { db } from './supabase.js';
const link=document.getElementById('account-link');
function render(session){link.textContent=session?'حساب کاربری من':'ورود / ثبت‌نام';link.href=session?'account.html':'login.html';}
db.auth.onAuthStateChange((_event,session)=>render(session));
