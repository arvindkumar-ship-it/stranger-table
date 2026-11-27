import {cache} from 'react';
import {redirect} from 'next/navigation';
import {identity} from './validation';
import {supabase} from './supabase/server';

export async function requireUser() {
  const db = await supabase();
  const {data:{user}} = await db.auth.getUser();
  if (!user?.email_confirmed_at) redirect('/login');
  return {db,user};
}

export const requireProfile = cache(async function requireProfile() {
  const {db,user} = await requireUser();
  const {data:profile,error} = await db.from('profiles').select('*').eq('id',user.id).maybeSingle();
  if (error) throw new Error('Unable to load profile');
  if (profile) return {db,user,profile};

  const metadata = user.user_metadata;
  const fields = identity.safeParse({
    ...metadata,
    adult: metadata.adult === true ? 'on' : '',
    terms: metadata.terms === true ? 'on' : ''
  });
  if (!fields.success) redirect('/onboarding');
  const {name,department,year} = fields.data;
  const {error:createError} = await db.rpc('create_profile',{
    p_college:null, p_name:name, p_department:department,
    p_year:year, p_adult:true, p_terms:true
  });
  if (createError) throw new Error('Unable to create your student profile');
  const {data:created,error:readError} = await db.from('profiles').select('*').eq('id',user.id).single();
  if (readError || !created) throw new Error('Unable to load your student profile');
  return {db,user,profile:created};
});

export async function requireStudent() {
  const ctx = await requireProfile();
  if (!ctx.profile.active || ctx.profile.verification !== 'approved') redirect('/onboarding');
  if (ctx.profile.role === 'admin') redirect('/admin');
  return ctx;
}

export async function requireAdmin() {
  const ctx = await requireProfile();
  if (ctx.profile.role !== 'admin' || !ctx.profile.active || ctx.profile.verification !== 'approved')
    redirect('/onboarding');
  return ctx;
}
