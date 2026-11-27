import Link from 'next/link';
import { z } from 'zod';
import { requireStudent } from '@/lib/auth';
import { TableButton } from '@/components/match-card';
import { inviteAgain, saveContact } from './actions';

const rows = z.array(z.object({
  id: z.string().uuid(), student_id: z.string().uuid(), display_name: z.string(),
  department: z.string(), academic_year: z.number(), my_contact: z.string().nullable(),
  shared_contact: z.string().nullable()
}));

export default async function Connections({searchParams}: {searchParams: Promise<{error?: string; saved?: string}>}) {
  const {db} = await requireStudent();
  const {data, error} = await db.rpc('my_connections');
  if (error) throw new Error('Unable to load connections');
  const connections = rows.parse(data);
  const query = await searchParams;
  return <>
    <header className="dash-heading"><p className="eyebrow">The second table</p><h1>Connections.</h1></header>
    {query.error && <p role="alert" className="error-box">{query.error==='time' ? 'Choose a free time within the next 30 days. Resolve any open invitation first. Each connection can send one invitation per hour.' : 'Could not save your contact. Refresh and try again.'}</p>}
    {query.saved && <p role="status" className="notice-box">Your contact preference is saved.</p>}
    {!connections.length && <section className="dash-card"><h2>No mutual connections yet</h2><p>After a completed meetup, open its details and choose whether to stay connected. When both of you say yes, you’ll see each other here.</p><Link href="/dashboard/matches">Open My Tables →</Link></section>}
    <div className="dash-grid">{connections.map(c=><article className="dash-card" key={c.id}>
      <h2>{c.display_name}</h2><p>{c.department} · Year {c.academic_year}</p>
      <details className="mt-4"><summary>Invite to another table</summary><form className="form-stack" action={inviteAgain}>
        <input type="hidden" name="id" value={c.id}/><label className="field">Date and time (IST)<input type="datetime-local" name="start" required/></label>
        <p>Same table category and duration. Your connection can accept or decline in My Tables.</p><button className="primary">Send invitation</button>
      </form></details>
      <details className="mt-4"><summary>Contact sharing</summary><form className="form-stack" action={saveContact}>
        <input type="hidden" name="id" value={c.id}/>
        <label className="field">Contact you choose to share<input name="contact" maxLength={120} defaultValue={c.my_contact ?? ''}/></label>
        <p>Save a handle or email to opt in. It becomes visible when you both share. Clear the field and save to withdraw.</p>
        <button className="secondary">Save contact preference</button>
      </form>{c.shared_contact && <p>Shared with you: {c.shared_contact}</p>}</details>
      <TableButton id={c.student_id} action="block">Block student</TableButton>
    </article>)}</div>
  </>;
}
