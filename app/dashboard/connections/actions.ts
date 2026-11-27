'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { requireStudent } from '@/lib/auth';
import { tx } from '@/lib/store/db';
import { inviteConnection, setConnectionContact, submitFeedback, voteConnection as vote } from '@/lib/store/core';

const uuid = z.string().uuid();
const choice = z.enum(['yes', 'no']).transform(value => value === 'yes');
const attended = z.object({
  id: uuid, happened: z.literal('yes'), experience: z.coerce.number().int().min(1).max(5),
  comfortable: choice, again: choice, note: z.string().trim().max(2000)
});

const missed = z.object({id: uuid, happened: z.literal('no'), note: z.string().trim().max(2000)});
const feedback = z.discriminatedUnion('happened', [attended, missed]);

function attempt(fn: () => unknown) {
  try { fn(); return false; } catch { return true; }
}

export async function saveFeedback(form: FormData) {
  const { profile } = await requireStudent();
  const result = feedback.safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/dashboard/matches?error=invalid');
  const v = result.data;
  const error = attempt(() => tx(d => submitFeedback(d, profile.id, v.id, {
    happened: v.happened === 'yes', experience: v.happened === 'yes' ? v.experience : null,
    comfortable: v.happened === 'yes' ? v.comfortable : null, again: v.happened === 'yes' ? v.again : null, note: v.note
  })));
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + v.id + (error ? '?error=feedback' : ''));
}

export async function voteConnection(form: FormData) {
  const { profile } = await requireStudent();
  const v = z.object({id: uuid, choice}).parse(Object.fromEntries(form));
  const error = attempt(() => tx(d => vote(d, profile.id, v.id, v.choice)));
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + v.id + (error ? '?error=vote' : ''));
}

export async function saveContact(form: FormData) {
  const { profile } = await requireStudent();
  const v = z.object({id: uuid, contact: z.string().trim().max(120)}).parse(Object.fromEntries(form));
  const error = attempt(() => tx(d => setConnectionContact(d, profile.id, v.id, v.contact)));
  revalidatePath('/dashboard/connections');
  redirect('/dashboard/connections?' + (error ? 'error=contact' : 'saved=1'));
}

export async function inviteAgain(form: FormData) {
  const { profile } = await requireStudent();
  const v = z.object({id: uuid, start: z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)}).safeParse(Object.fromEntries(form));
  if (!v.success) redirect('/dashboard/connections?error=time');
  const start = new Date(v.data.start + ':00+05:30');
  if (!Number.isFinite(start.getTime())) redirect('/dashboard/connections?error=time');
  let matchId: string | null = null;
  try { matchId = tx(d => inviteConnection(d, profile.id, v.data.id, start.toISOString())); } catch { matchId = null; }
  if (!matchId) redirect('/dashboard/connections?error=time');
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + matchId);
}
