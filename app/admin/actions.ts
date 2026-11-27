'use server';

import {revalidatePath} from 'next/cache';
import {z} from 'zod';
import {requireAdmin} from '@/lib/auth';

export async function setStudentAccess(form:FormData) {
  const {db} = await requireAdmin();
  const {id, action} = z.object({
    id: z.string().uuid(),
    action: z.enum(['suspend','restore'])
  }).parse(Object.fromEntries(form));
  const {error} = await db.rpc('admin_student', {
    p_user: id, p_active: action === 'restore', p_verification: 'approved'
  });
  if (error) throw new Error('Unable to change student access');
  revalidatePath('/admin');
}
