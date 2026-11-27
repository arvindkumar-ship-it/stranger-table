begin;
create or replace function public.create_profile(p_college uuid,p_name text,p_department text,p_year int,p_adult boolean,p_terms boolean) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from auth.users where id=auth.uid() and email_confirmed_at is not null) then raise exception 'Verified email required'; end if;
 if p_adult is distinct from true or p_terms is distinct from true or coalesce(length(trim(p_name)),0) not between 1 and 100 or coalesce(length(trim(p_department)),0) not between 1 and 100 or p_year is null or p_year not between 1 and 8 then raise exception 'Invalid registration'; end if;
 if not exists(select 1 from public.colleges where id='9ea60000-0000-4000-8000-000000000001' and active) then raise exception 'Campus unavailable'; end if;
 insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted,institutional_email,verification)
 values(auth.uid(),'9ea60000-0000-4000-8000-000000000001',trim(p_name),trim(p_department),p_year,true,true,false,'approved') on conflict(id) do nothing;
end $$;
revoke all on function public.create_profile(uuid,text,text,int,boolean,boolean) from public,anon;
grant execute on function public.create_profile(uuid,text,text,int,boolean,boolean) to authenticated;

update public.profiles p set verification='approved'
from auth.users u where p.id=u.id and u.email_confirmed_at is not null
and p.role='student' and p.active and p.verification='pending';

create table public.portal_activity (
 id bigint generated always as identity primary key,
 occurred_at timestamptz not null default clock_timestamp(),
 actor_id uuid, subject_id uuid, event text not null, state text
);
alter table public.portal_activity enable row level security;
revoke all on public.portal_activity from public, anon, authenticated;
grant select on public.portal_activity to authenticated;
create policy admin_activity on public.portal_activity for select to authenticated using(public.is_admin());

create function public.log_auth_activity() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if tg_op='INSERT' then
  insert into public.portal_activity(actor_id,subject_id,event) values(new.id,new.id,'Account registered');
 end if;
 if new.email_confirmed_at is not null and (tg_op='INSERT' or old.email_confirmed_at is distinct from new.email_confirmed_at) then
  update public.profiles set verification='approved' where id=new.id and role='student' and active and verification='pending';
  insert into public.portal_activity(actor_id,subject_id,event) values(new.id,new.id,'Email verified');
 end if;
 if new.last_sign_in_at is not null and (tg_op='INSERT' or old.last_sign_in_at is distinct from new.last_sign_in_at) then
  insert into public.portal_activity(actor_id,subject_id,event) values(new.id,new.id,'Signed in');
 end if;
 return new;
end $$;
create trigger portal_auth_events after insert or update of email_confirmed_at,last_sign_in_at on auth.users
for each row execute function public.log_auth_activity();

-- Store identifiers and lifecycle states only. Drafts, messages and report text stay private.
create function public.log_portal_activity() returns trigger language plpgsql security definer set search_path='' as $$
declare record_data jsonb; subject uuid; label text; status_text text;
begin
 if tg_op='DELETE' then record_data:=to_jsonb(old); else record_data:=to_jsonb(new); end if;
 subject:=coalesce((record_data->>'user_id')::uuid,(record_data->>'reporter_id')::uuid,(record_data->>'id')::uuid);
 label:=tg_argv[0];
 status_text:=coalesce(record_data->>'status',lower(tg_op));
 if tg_table_name='profiles' and tg_op='UPDATE' then
  if new.active is distinct from old.active then status_text:=case when new.active then 'restored' else 'suspended' end;
  elsif new.onboarding_complete and not old.onboarding_complete then status_text:='preferences completed';
  else status_text:='updated'; end if;
 elsif tg_table_name='match_participants' and tg_op='UPDATE' then status_text:='responded';
 end if;
 insert into public.portal_activity(actor_id,subject_id,event,state) values(auth.uid(),subject,label,status_text);
 return null;
end $$;
create trigger portal_events after insert or update or delete on public.profiles for each row execute function public.log_portal_activity('Profile');
create trigger portal_events after insert or update or delete on public.onboarding_drafts for each row execute function public.log_portal_activity('Matching preferences');
create trigger portal_events after insert or update or delete on public.match_requests for each row execute function public.log_portal_activity('Table request');
create trigger portal_events after insert or update or delete on public.match_participants for each row execute function public.log_portal_activity('Invitation');
create trigger portal_events after insert or update or delete on public.matches for each row execute function public.log_portal_activity('Table');
create trigger portal_events after insert or update or delete on public.reports for each row execute function public.log_portal_activity('Safety report');
create trigger portal_events after insert or update or delete on public.blocked_users for each row execute function public.log_portal_activity('Student block');
create trigger portal_events after insert or update or delete on public.meetup_feedback for each row execute function public.log_portal_activity('Meetup feedback');
create trigger portal_events after insert or update or delete on public.connections for each row execute function public.log_portal_activity('Connection');
create trigger portal_events after insert or update or delete on public.notifications for each row execute function public.log_portal_activity('Notification');
create trigger portal_events after insert or update or delete on public.meetup_locations for each row execute function public.log_portal_activity('Meetup location');
create trigger portal_events after insert or update or delete on public.group_registrations for each row execute function public.log_portal_activity('Group registration');
create trigger portal_events after insert or update or delete on public.favourite_cards for each row execute function public.log_portal_activity('Favourite card');
create trigger portal_events after insert or update or delete on public.group_sessions for each row execute function public.log_portal_activity('Group session');
create trigger portal_events after insert or update or delete on public.announcements for each row execute function public.log_portal_activity('Announcement');
revoke all on function public.log_auth_activity(),public.log_portal_activity() from public,anon,authenticated;
commit;
