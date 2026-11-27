'use server';
import {redirect} from 'next/navigation';
import {supabase} from '@/lib/supabase/server';
import {registration,email,password} from '@/lib/validation';
import {z} from 'zod';
const fail=(path:string,message:string):never=>redirect(`${path}?error=${encodeURIComponent(message)}`);
function site(){return new URL(process.env.NEXT_PUBLIC_SITE_URL!).origin;}
export async function register(form:FormData){const parsed=registration.safeParse(Object.fromEntries(form));if(!parsed.success)return fail('/register',parsed.error.issues[0].message);const v=parsed.data;const db=await supabase();const {error}=await db.auth.signUp({email:v.email,password:v.password,options:{emailRedirectTo:site()+'/auth/callback',data:{name:v.name,department:v.department,year:v.year,adult:true,terms:true}}});if(error)return fail('/register','Registration failed. Try again or contact support.');redirect('/login?notice=Check+your+email+to+verify+your+account');}
export async function login(form:FormData){const parsed=z.object({email,password:z.string().min(1).max(72)}).safeParse(Object.fromEntries(form));if(!parsed.success)return fail('/login','Enter a valid email and password');const db=await supabase();const {error}=await db.auth.signInWithPassword(parsed.data);if(error)return fail('/login','Login failed. Verify your email and check your credentials.');redirect('/dashboard');}

export async function logout(){const db=await supabase();const {error}=await db.auth.signOut();if(error)throw new Error('Unable to sign out');redirect('/login');}
export async function forgot(form:FormData){const parsed=email.safeParse(form.get('email'));if(!parsed.success)return fail('/forgot-password','Enter a valid email');const db=await supabase();await db.auth.resetPasswordForEmail(parsed.data,{redirectTo:site()+'/auth/callback?next=/reset-password'});redirect('/forgot-password?notice=If+the+account+exists,+a+reset+link+has+been+requested');}
export async function reset(form:FormData){const parsed=z.object({password,confirm:password}).refine(v=>v.password===v.confirm).safeParse(Object.fromEntries(form));if(!parsed.success)return fail('/reset-password','Passwords must match and contain at least 8 characters');const db=await supabase();const {data:{user}}=await db.auth.getUser();if(!user)return fail('/login','Request a fresh password reset link');const {error}=await db.auth.updateUser({password:parsed.data.password});if(error)return fail('/reset-password','Unable to change password. Request a new link.');await db.auth.signOut();redirect('/login?notice=Password+updated.+Please+sign+in');}
