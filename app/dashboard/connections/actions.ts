'use server';

import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { z } from 'zod';
import { requireStudent } from '@/lib/auth';

const uuid = z.string().uuid();
const choice = z.enum(['yes', 'no']).transform(value => value === 'yes');
const attended = z.object({
  id: uuid, happened: z.literal('yes'), experience: z.coerce.number().int().min(1).max(5),
  comfortable: choice, again: choice, note: z.string().trim().max(2000)
});

const missed = z.object({id: uuid, happened: z.literal('no'), note: z.string().trim().max(2000)});
const feedback = z.discriminatedUnion('happened', [attended, missed]);

export async function saveFeedback(form: FormData) {
  const { db } = await requireStudent();
  const result = feedback.safeParse(Object.fromEntries(form));
  if (!result.success) redirect('/dashboard/matches?error=invalid');
  const v = result.data;
  const { error } = await db.rpc('submit_feedback', {
    p_match: v.id, p_happened: v.happened === 'yes', p_experience: v.happened === 'yes' ? v.experience : null,
    p_comfortable: v.happened === 'yes' ? v.comfortable : null, p_again: v.happened === 'yes' ? v.again : null, p_feedback: v.note
  });
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + v.id + (error ? '?error=feedback' : ''));
}

export async function voteConnection(form: FormData) {
  const { db } = await requireStudent();
  const v = z.object({id: uuid, choice}).parse(Object.fromEntries(form));
  const { error } = await db.rpc('vote_connection', {p_match: v.id, p_yes: v.choice});
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + v.id + (error ? '?error=vote' : ''));
}

export async function saveContact(form: FormData) {
  const { db } = await requireStudent();
  const v = z.object({id: uuid, contact: z.string().trim().max(120)}).parse(Object.fromEntries(form));
  const { error } = await db.rpc('set_connection_contact', {p_connection: v.id, p_contact: v.contact});
  revalidatePath('/dashboard/connections');
  redirect('/dashboard/connections?' + (error ? 'error=contact' : 'saved=1'));
}

export async function inviteAgain(form: FormData) {
  const { db } = await requireStudent();
  const v = z.object({id: uuid, start: z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/)}).safeParse(Object.fromEntries(form));
  if (!v.success) redirect('/dashboard/connections?error=time');
  const start = new Date(v.data.start + ':00+05:30');
  if (!Number.isFinite(start.getTime())) redirect('/dashboard/connections?error=time');
  const { data, error } = await db.rpc('invite_connection', {p_connection: v.data.id, p_start: start.toISOString()});
  if (error) redirect('/dashboard/connections?error=time');
  revalidatePath('/dashboard', 'layout');
  redirect('/dashboard/matches/' + data);
}
