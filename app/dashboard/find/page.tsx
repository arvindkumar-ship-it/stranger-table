import Link from 'next/link';
import {requireStudent} from '@/lib/auth';
import {findTable} from '../actions';
import {dateLabel} from '@/lib/matches';
import {read} from '@/lib/store/db';
import {openSlots, waitingRequests} from '@/lib/store/core';

const errors: Record<string, string> = {
  invalid: 'Choose a valid future date and time within 30 days.',
  waiting: 'You already have a waiting request. Cancel it in My Tables to request a different slot.',
  busy: 'You already have a table that overlaps this time.',
  limit: 'Too many requests in the last hour. Try again a little later.',
  location: 'No approved meeting location is active. Ask an admin to add one.',
  not_eligible: 'Finish your matching preferences first.'
};

// IST date and time parts so a "join" button can submit exactly the same slot.
function istParts(value: string) {
  const date = new Intl.DateTimeFormat('en-CA', {timeZone: 'Asia/Kolkata', year: 'numeric', month: '2-digit', day: '2-digit'}).format(new Date(value));
  const time = new Intl.DateTimeFormat('en-GB', {timeZone: 'Asia/Kolkata', hour: '2-digit', minute: '2-digit', hourCycle: 'h23'}).format(new Date(value));
  return {date, time};
}

export default async function Page({searchParams}: {searchParams: Promise<{category?: string; error?: string}>}) {
  const query = await searchParams;
  const {profile} = await requireStudent();
  if (!profile.onboarding_complete) return <section className="dash-card"><h1>Set up your first table</h1><p>Add your interests and available times so we can find a match.</p><Link className="primary" href="/onboarding">Set matching preferences</Link></section>;
  const {cats, locations, queue, slots} = read(d => ({
    cats: d.table_categories.filter(c => c.active && !c.is_group),
    locations: d.meetup_locations.filter(l => l.college_id === profile.college_id && l.active),
    queue: waitingRequests(d, profile.id),
    slots: openSlots(d, profile.id)
  }));
  return <>
    <header className="dash-heading"><p className="eyebrow">Find a stranger</p><h1>Choose your next hello.</h1>
      <p>Pick a table and a time. You are matched with another student who picks the same table, date, time, duration and matching mode — or join one of the open tables below in one tap.</p></header>
    {query.error && <p className="error-box" role="alert">{errors[query.error] ?? 'Unable to create request. Check your existing requests, overlapping tables and approved locations.'}</p>}
    {queue.length ? <section className="dash-card"><h2>Already in the queue</h2><p>{queue[0].category} · {dateLabel(queue[0].starts_at)}</p><Link href="/dashboard/matches">Manage waiting request →</Link></section>
      : !locations.length ? <section className="dash-card"><h2>No approved meeting locations yet</h2><p>An administrator must add a public campus location before you can request a table.</p></section>
      : <>
        {slots.length > 0 && <section className="mb-6"><h2 className="dash-section">Strangers waiting right now</h2><p className="dash-empty">Anonymous — you only see the table and time. Joining creates an instant invitation for both of you.</p>
          <div className="dash-grid">{slots.map(s => {
            const {date, time} = istParts(s.starts_at);
            return <form key={`${s.category_id}${s.starts_at}${s.duration}${s.mode}`} action={findTable} className="dash-card">
              <input type="hidden" name="category" value={s.category_id}/><input type="hidden" name="date" value={date}/>
              <input type="hidden" name="time" value={time}/><input type="hidden" name="duration" value={s.duration}/><input type="hidden" name="mode" value={s.mode}/>
              <h2>{s.category}</h2><p>{dateLabel(s.starts_at)} · {s.duration} min · {s.mode === 'interest' ? 'Shared interests' : 'Mystery match'}</p>
              <p>{s.waiting} {s.waiting === 1 ? 'student is' : 'students are'} waiting</p>
              <button className="primary">Join this table</button>
            </form>;
          })}</div></section>}
        <form action={findTable} className="dash-card form-stack dash-form">
          <h2>Request your own slot</h2>
          <label className="field">Table category<select name="category" defaultValue={query.category ?? profile.preferred_category ?? ''} required><option value="" disabled>Choose a table</option>{cats.map(c => <option value={c.id} key={c.id}>{c.name}</option>)}</select></label>
          <label className="field">Date<input type="date" name="date" required/></label>
          <label className="field">Start time (India Standard Time)<input type="time" name="time" step={900} required/></label>
          <label className="field">Duration<select name="duration" defaultValue={profile.preferred_duration}>{[15, 30, 45, 60].map(n => <option key={n} value={n}>{n} minutes</option>)}</select></label>
          <label className="field">Matching mode<select name="mode"><option value="interest">Shared interests</option><option value="mystery">Mystery match</option></select></label>
          <p>Meet only at an approved public campus location. Identities stay private until both accept — then you can chat inside the app.</p>
          <button className="primary" disabled={!cats.length}>Find my stranger</button>
        </form>
      </>}
  </>;
}
