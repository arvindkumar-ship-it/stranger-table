begin;

-- A post-meetup vote is separate from the preference recorded in private feedback.
create table public.connection_votes (
  match_id uuid not null, user_id uuid not null, interested boolean not null,
  primary key (match_id,user_id),
  foreign key (match_id,user_id) references public.match_participants on delete cascade
);
alter table public.connection_votes enable row level security;
revoke all on public.connection_votes from public,anon,authenticated;
grant select on public.connection_votes to authenticated;
create policy own_vote on public.connection_votes for select to authenticated using (user_id=auth.uid());

alter table public.connections add column contact_text_a text check(length(contact_text_a)<=120),
  add column contact_text_b text check(length(contact_text_b)<=120);
alter table public.connections add column last_invited_at timestamptz;

-- A missed meeting has no experience to rate.
alter table public.meetup_feedback alter column comfortable drop not null, alter column meet_again drop not null;

create or replace function public.submit_feedback(p_match uuid,p_happened boolean,p_experience int,p_comfortable boolean,p_again boolean,p_feedback text)
returns void language plpgsql security definer set search_path='' as $$
declare responses int; attended int; participant uuid;
begin
  perform public.schedule_lock();
  if not public.eligible(auth.uid()) or not exists (
    select 1 from public.match_participants mp join public.matches m on m.id=mp.match_id
    where m.id=p_match and mp.user_id=auth.uid() and m.status in ('confirmed','completed','no_show') and m.ends_at<=now()
  ) then raise exception 'Feedback unavailable'; end if;
  if exists(select 1 from public.meetup_feedback where match_id=p_match and user_id=auth.uid()) then return; end if;
  if not exists(select 1 from public.matches where id=p_match and status='confirmed') then raise exception 'Table closed'; end if;
  if p_happened and (p_experience is null or p_comfortable is null or p_again is null) then raise exception 'Incomplete feedback'; end if;
  insert into public.meetup_feedback(match_id,user_id,happened,experience,comfortable,meet_again,private_feedback)
    values(p_match,auth.uid(),p_happened,p_experience,p_comfortable,p_again,coalesce(p_feedback,''));
  select count(*),count(*) filter(where happened) into responses,attended from public.meetup_feedback where match_id=p_match;
  if responses=2 then
    if attended=2 then
      update public.matches set status='completed' where id=p_match;
      for participant in select user_id from public.match_participants where match_id=p_match loop
        perform public.refresh_achievements(participant);
      end loop;
      perform public.notify_match(p_match,'match_completed','Your table is complete. Open it to choose whether to stay connected.');
    elsif attended=0 then
      update public.matches set status='no_show' where id=p_match;
    else
      insert into public.portal_activity(subject_id,event,state) values(p_match,'Attendance review','Conflicting confirmations');
    end if;
  end if;
end $$;

create function public.vote_connection(p_match uuid,p_yes boolean) returns void
language plpgsql security definer set search_path='' as $$
declare peer uuid;
begin
  perform public.schedule_lock();
  select b.user_id into peer from public.match_participants a join public.match_participants b using(match_id)
    join public.matches m on m.id=a.match_id where m.id=p_match and m.status='completed'
    and a.user_id=auth.uid() and b.user_id<>a.user_id;
  if peer is null or not public.eligible(auth.uid()) or not public.eligible(peer) or public.is_blocked(auth.uid(),peer)
    then raise exception 'Connection unavailable'; end if;
  insert into public.connection_votes values(p_match,auth.uid(),p_yes) on conflict do nothing;
  if (select count(*) from public.connection_votes where match_id=p_match and interested)=2 then
    insert into public.connections(user_a,user_b,match_id) values(least(peer,auth.uid()),greatest(peer,auth.uid()),p_match) on conflict do nothing;
    if found then perform public.notify_match(p_match,'new_connection','You both chose a second table. Open Connections.'); end if;
  end if;
end $$;

create function public.visible_connections() returns setof public.connections language sql stable security definer set search_path='' as $$
  select c.* from public.connections c where auth.uid() in (user_a,user_b)
    and public.eligible(c.user_a) and public.eligible(c.user_b) and not public.is_blocked(c.user_a,c.user_b)
$$;
revoke all on function public.visible_connections() from public,anon,authenticated;

create or replace function public.my_connections() returns jsonb language sql stable security definer set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'student_id',p.id,'display_name',p.display_name,
   'department',p.department,'academic_year',p.academic_year,'bio',p.bio,'photo_path',p.photo_path,
   'my_contact',case when c.user_a=auth.uid() then c.contact_text_a else c.contact_text_b end,
   'shared_contact',case when c.contact_text_a is not null and c.contact_text_b is not null then
     case when c.user_a=auth.uid() then c.contact_text_b else c.contact_text_a end end) order by c.created_at desc),'[]'::jsonb)
 from public.visible_connections() c join public.profiles p on p.id=case when c.user_a=auth.uid() then c.user_b else c.user_a end
$$;

create function public.set_connection_contact(p_connection uuid,p_contact text) returns void
language plpgsql security definer set search_path='' as $$
declare value text:=nullif(trim(p_contact),'');
begin
  perform public.schedule_lock();
  if not exists(select 1 from public.visible_connections() where id=p_connection) then raise exception 'Connection unavailable'; end if;
  update public.connections set contact_text_a=case when user_a=auth.uid() then value else contact_text_a end,
    contact_text_b=case when user_b=auth.uid() then value else contact_text_b end where id=p_connection;
end $$;

create function public.invite_connection(p_connection uuid,p_start timestamptz) returns uuid
language plpgsql security definer set search_path='' as $$
declare c public.connections%rowtype; previous public.matches%rowtype; mid uuid; loc uuid; finish timestamptz; campus uuid;
begin
  perform public.schedule_lock();
  select * into c from public.visible_connections() where id=p_connection;
  if not found then raise exception 'Connection unavailable'; end if;
  select a.college_id into campus from public.profiles a join public.profiles b on b.college_id=a.college_id where a.id=c.user_a and b.id=c.user_b;
  select * into previous from public.matches where id=c.match_id;
  if campus is null or previous.id is null or not exists(select 1 from public.table_categories where id=previous.category_id and active and not is_group) then raise exception 'Table unavailable'; end if;
  if p_start is null or p_start<=now() or p_start>now()+interval '30 days' or c.last_invited_at>now()-interval '1 hour' then raise exception 'Invalid time or recent invitation'; end if;
  finish:=p_start+(previous.ends_at-previous.starts_at);
  if public.busy(c.user_a,p_start,finish) or public.busy(c.user_b,p_start,finish) or exists(
    select 1 from public.matches m join public.match_participants a on a.match_id=m.id join public.match_participants b on b.match_id=m.id
    where a.user_id=c.user_a and b.user_id=c.user_b and m.status in ('pending','partially_accepted') and m.expires_at>now()
  ) then raise exception 'Invitation unavailable'; end if;
  select id into loc from public.meetup_locations where active and college_id=campus order by (id=previous.location_id) desc,id limit 1;
  if loc is null then raise exception 'No approved location'; end if;
  insert into public.matches(college_id,category_id,location_id,starts_at,ends_at,expires_at,status)
    values(campus,previous.category_id,loc,p_start,finish,least(p_start,now()+make_interval(hours=>(select invitation_hours from public.platform_settings where id))),'partially_accepted') returning id into mid;
  insert into public.match_participants(match_id,user_id,accepted_at) values(mid,c.user_a,case when c.user_a=auth.uid() then now() end),(mid,c.user_b,case when c.user_b=auth.uid() then now() end);
  update public.connections set last_invited_at=now() where id=c.id;
  perform public.notify_match(mid,'new_match','A second table has been proposed. Open My Tables for details.');
  return mid;
end $$;

revoke all on function public.vote_connection(uuid,boolean),public.set_connection_contact(uuid,text),public.invite_connection(uuid,timestamptz) from public,anon;
grant execute on function public.vote_connection(uuid,boolean),public.set_connection_contact(uuid,text),public.invite_connection(uuid,timestamptz) to authenticated;
commit;
