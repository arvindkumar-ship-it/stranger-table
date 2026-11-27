'use server';
import { z } from 'zod';
import { requireStudent } from '@/lib/auth';

export async function setFavourite(card: string, save: boolean) {
  const { db } = await requireStudent();
  const result = z.tuple([z.string().uuid(), z.boolean()]).safeParse([card, save]);
  if (!result.success) return false;
  const { error } = await db.rpc('set_favourite', {p_card: card, p_save: save});
  return !error;
}
