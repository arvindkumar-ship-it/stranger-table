'use server';
import {requireStudent} from '@/lib/auth';
import {revalidatePath} from 'next/cache';
import {redirect} from 'next/navigation';
export async function readAll() {
  const {db}=await requireStudent();
  const {error}=await db.rpc('read_notification',{p_id:null});
  if(error) redirect('/dashboard/notifications?error=read');
  revalidatePath('/dashboard','layout');
}
