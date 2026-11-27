import { z } from 'zod';
import { cache } from 'react';
import { requireStudent } from './auth';

const passport = z.object({
  completed:z.number(), departments:z.number(), categories:z.number(),
  badges:z.array(z.object({slug:z.string(),name:z.string(),description:z.string(),progress:z.number(),target:z.number(),earned:z.boolean()}))
});
export const loadPassport=cache(async function loadPassport() {
  const {db}=await requireStudent();
  const {data,error}=await db.rpc('my_passport');
  if (error) throw new Error('Unable to load your passport');
  return passport.parse(data);
});
