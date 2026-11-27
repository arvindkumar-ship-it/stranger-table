'use server';
import {z} from 'zod';
import {redirect} from 'next/navigation';
import {revalidatePath} from 'next/cache';
import {requireStudent} from '@/lib/auth';
import {tx} from '@/lib/store/db';
import {AppError, blockStudent, cancelMatch, cancelRequest, readNotification, reportMatch, requestMatch, respondMatch} from '@/lib/store/core';

const id = z.string().uuid();
const request = z.object({category: id, date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/), time: z.string().regex(/^\d{2}:\d{2}$/),
  duration: z.coerce.number().refine(n => [15, 30, 45, 60].includes(n)), mode: z.enum(['interest', 'mystery'])});
const code = (e: unknown) => e instanceof AppError ? e.code : 'request';

export async function findTable(form: FormData) {
  const {profile} = await requireStudent();
  if (!profile.onboarding_complete) redirect('/onboarding');
  const v = request.safeParse(Object.fromEntries(form));
  if (!v.success) redirect('/dashboard/find?error=invalid');
  const d = v.data;
  const start = new Date(`${d.date}T${d.time}:00+05:30`);
  if (!Number.isFinite(start.getTime()) || start <= new Date() || start.getTime() > Date.now() + 30 * 86400000) redirect('/dashboard/find?error=invalid');
  let error: string | null = null;
  let matched = false;
  try {
    matched = !!tx(db => requestMatch(db, profile.id, {category: d.category, start: start.toISOString(), duration: d.duration, mode: d.mode})).matchId;
  } catch (e) { error = code(e); }
  if (error) redirect('/dashboard/find?error=' + error);
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches' + (matched ? '?matched=1' : '?queued=1'));
}

export async function tableAction(form: FormData) {
  const {profile} = await requireStudent();
  const v = z.object({id, action: z.enum(['accept', 'decline', 'cancel', 'leave', 'block', 'read'])}).safeParse(Object.fromEntries(form));
  if (!v.success) redirect('/dashboard/matches?error=invalid');
  const {id: target, action} = v.data;
  const me = profile.id;
  let failed = false;
  let status: string | void = undefined;
  try {
    status = tx(d => {
      if (action === 'read') return readNotification(d, me, target);
      if (action === 'leave') return cancelRequest(d, me, target);
      if (action === 'cancel') return cancelMatch(d, me, target);
      if (action === 'block') return blockStudent(d, me, target);
      return respondMatch(d, me, target, action === 'accept');
    });
  } catch { failed = true; }
  revalidatePath('/dashboard', 'layout');
  if (action === 'read') redirect('/dashboard/notifications' + (failed ? '?error=action' : ''));
  // After both accept, take the student straight to the table where the chat button is.
  if (!failed && status === 'confirmed') redirect('/dashboard/matches/' + target);
  redirect('/dashboard/matches' + (failed ? '?error=action' : ''));
}

export async function reportTable(form: FormData) {
  const {profile} = await requireStudent();
  const v = z.object({id, category: z.enum(['harassment', 'inappropriate_behaviour', 'fake_profile', 'spam', 'safety_concern', 'other']),
    details: z.string().trim().min(1).max(2000)}).safeParse(Object.fromEntries(form));
  if (!v.success) redirect('/dashboard/matches?error=invalid');
  let failed = false;
  try { tx(d => reportMatch(d, profile.id, v.data.id, v.data.category, v.data.details)); } catch { failed = true; }
  redirect('/dashboard/matches?' + (failed ? 'error=action' : 'reported=1'));
}
