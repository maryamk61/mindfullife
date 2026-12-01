import { db,page } from './supabase.js';
const form=document.getElementById('form'),message=document.getElementById('message');
message.textContent='در حال بررسی لینک بازیابی… اگر فرم ظاهر نشد، لینک جدید درخواست کن.';
db.auth.onAuthStateChange(event=>{if(event==='PASSWORD_RECOVERY'){form.hidden=false;message.textContent='رمز جدیدت را وارد کن.';}});
form.onsubmit=async e=>{e.preventDefault();const button=form.querySelector('button');button.disabled=true;try{const {error}=await db.auth.updateUser({password:document.getElementById('password').value});if(error)throw error;location.replace(page('account.html'));}catch{message.textContent='تغییر رمز انجام نشد. لینک بازیابی جدید درخواست کن.';}finally{button.disabled=false;}};
