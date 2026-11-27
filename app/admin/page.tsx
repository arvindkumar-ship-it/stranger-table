import Link from 'next/link';
import {requireAdmin} from '@/lib/auth';
import {logout} from '@/app/auth/actions';
import {AuthShell} from '@/components/auth-shell';
import {setStudentAccess} from './actions';

export default async function Page() {
  const {db} = await requireAdmin();
  const {data:students,error} = await db.from('profiles')
    .select('id,display_name,department,verification,active')
    .eq('role','student').order('created_at',{ascending:false});
  return <AuthShell title="Campus administration" subtitle="Review student activity and manage campus access.">
    <Link className="primary" href="/admin/activity">View activity log</Link>
    <Link className="secondary" href="/admin/locations">Manage approved meetup locations</Link>
    <h2>Student accounts</h2>
    {error && <p role="alert">Unable to load students.</p>}
    {!error && !students?.length && <p>No student profiles yet.</p>}
    {students?.map(student => {
      const enabled = student.active && student.verification === 'approved';
      return <form key={student.id} action={setStudentAccess} className="form-stack option">
        <strong>{student.display_name} · {student.department}</strong>
        <p>{enabled ? 'Active' : 'Access restricted'}</p>
        <input type="hidden" name="id" value={student.id}/>
        <button className="secondary" name="action" value={enabled?'suspend':'restore'}>
          {enabled?'Suspend access':'Restore access'}
        </button>
      </form>;
    })}
    <form action={logout}><button className="secondary">Sign out</button></form>
  </AuthShell>;
}
