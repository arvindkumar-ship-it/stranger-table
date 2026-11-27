import {z} from 'zod';
export const email=z.string().trim().email().max(254);
export const password=z.string().min(8).max(72);
export const identity=z.object({name:z.string().trim().min(1).max(100),department:z.string().trim().min(1).max(100),year:z.coerce.number().int().min(1).max(8),adult:z.literal('on'),terms:z.literal('on')});
export const registration=identity.extend({email,password,confirm:password}).refine(v=>v.password===v.confirm,{message:'Passwords must match'});
export const personal=z.object({name:z.string().trim().min(1).max(100),bio:z.string().trim().max(500),department:z.string().trim().min(1).max(100),year:z.coerce.number().int().min(1).max(8)});
export const selections=z.array(z.string().uuid()).min(1).max(32);
export const meetup=z.object({category:z.string().uuid(),duration:z.coerce.number().refine(v=>[15,30,45,60].includes(v)),mode:z.enum(['one-to-one','group']),days:z.array(z.coerce.number().int().min(0).max(6)).min(1).max(7),start:z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),end:z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/)}).refine(v=>v.start<v.end,{message:'End time must follow start time'});
