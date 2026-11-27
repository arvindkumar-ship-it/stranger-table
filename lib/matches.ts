import {z} from 'zod';
import {requireStudent} from './auth';
export const matchSchema=z.object({id:z.string().uuid(),status:z.enum(['pending','partially_accepted','confirmed','declined','expired','cancelled','completed','no_show']),category:z.string(),starts_at:z.string(),ends_at:z.string(),expires_at:z.string(),location:z.string(),accepted:z.boolean(),stranger_id:z.string(),common_interests:z.array(z.string()),profile:z.object({id:z.string().uuid(),display_name:z.string(),photo_path:z.string().nullable(),department:z.string(),academic_year:z.number(),bio:z.string()}).nullable()});
export type Match=z.infer<typeof matchSchema>;
export async function loadMatches(){const {db,profile}=await requireStudent();if(!profile.onboarding_complete)return [];const {data,error}=await db.rpc('my_matches');if(error)throw new Error('Unable to load tables');return z.array(matchSchema).parse(data);}
export function dateLabel(value:string){return new Intl.DateTimeFormat('en-IN',{dateStyle:'medium',timeStyle:'short',timeZone:'Asia/Kolkata'}).format(new Date(value));}
