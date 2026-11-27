import Link from 'next/link';
import {requireAdmin} from '@/lib/auth';
import {dateLabel} from '@/lib/matches';

export default async function Page({searchParams}:{searchParams:Promise<{before?:string}>}) {
  const {before} = await searchParams;
  const {db} = await requireAdmin();
  let query = db.from('portal_activity').select('id,occurred_at,actor_id,subject_id,event,state')
    .order('id',{ascending:false}).limit(51);
  if (before && /^\d{1,18}$/.test(before)) query = query.lt('id',before);
  const {data,error} = await query;
  if (error) throw new Error('Unable to load the campus activity log');
  const events = (data ?? []).slice(0,50);
  const ids = [...new Set(events.flatMap(row => [row.actor_id,row.subject_id]).filter(Boolean))];
  const profiles = ids.length ? await db.from('profiles').select('id,display_name').in('id',ids) : null;
  const names = new Map(profiles?.data?.map(p => [p.id,p.display_name] as const));
  return <main className="dash-main">
    <header className="dash-heading">
      <Link href="/admin">← Administration</Link><h1>Activity log</h1>
      <p>Account, matching and moderation events. Times are in India Standard Time.</p>
      <Link href="/admin/activity">Show latest</Link>
    </header>
    {events.length===0 && <p>No activity on this page yet.</p>}
    {events.map(row => <article className="dash-card mb-3" key={row.id}>
      <strong>{row.event}{row.state ? ' · '+row.state : ''}</strong>
      <p>{dateLabel(row.occurred_at)} · {names.get(row.actor_id) ?? row.actor_id ?? 'System'}</p>
      {row.subject_id && row.actor_id!==row.subject_id && <small>Related record · {names.get(row.subject_id) ?? row.subject_id}</small>}
    </article>)}
    {(data?.length??0)>50 && <Link href={'/admin/activity?before='+events[events.length-1].id}>Older events →</Link>}
  </main>;
}
