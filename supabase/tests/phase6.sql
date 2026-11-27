-- Integration test for an isolated Supabase test database; fixtures are rolled back.
begin;
insert into auth.users(id,email,email_confirmed_at) values ('10000000-0000-0000-0000-000000000001','fixture-a@example.invalid',now()),('10000000-0000-0000-0000-000000000002','fixture-b@example.invalid',now());
insert into public.colleges(id,name) values('20000000-0000-0000-0000-000000000001','Integration fixture campus');
insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted,verification,onboarding_complete) values ('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','Fixture A','IT',2,true,true,'approved',true),('10000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000001','Fixture B','CSE',3,true,true,'approved',true);
insert into public.meetup_locations(college_id,name) values('20000000-0000-0000-0000-000000000001','Fixture public cafe');

insert into public.matches(id,college_id,category_id,location_id,starts_at,ends_at,expires_at,status)
select '30000000-0000-4000-8000-000000000001',l.college_id,c.id,l.id,now()-interval '2 hours',now()-interval '90 minutes',now()-interval '3 hours','confirmed'
from public.table_categories c,public.meetup_locations l where c.slug='chai' and l.name='Fixture public cafe';
insert into public.match_participants(match_id,user_id,accepted_at)
select '30000000-0000-4000-8000-000000000001',id,now()-interval '4 hours' from public.profiles where display_name in ('Fixture A','Fixture B');

insert into public.matches(id,college_id,category_id,location_id,starts_at,ends_at,expires_at,status)
select x.id,college_id,category_id,location_id,starts_at,ends_at,expires_at,status from public.matches
cross join (values ('30000000-0000-4000-8000-000000000002'::uuid),('30000000-0000-4000-8000-000000000003'::uuid),('30000000-0000-4000-8000-000000000004'::uuid)) x(id)
where public.matches.id='30000000-0000-4000-8000-000000000001';
insert into public.match_participants(match_id,user_id,accepted_at)
select m.id,p.id,now()-interval '3 hours' from public.matches m cross join public.profiles p
where m.id in ('30000000-0000-4000-8000-000000000002','30000000-0000-4000-8000-000000000003','30000000-0000-4000-8000-000000000004')
and p.display_name in ('Fixture A','Fixture B');
set local role authenticated;
do $$
declare
 a uuid:='10000000-0000-0000-0000-000000000001';
 b uuid:='10000000-0000-0000-0000-000000000002';
 m uuid:='30000000-0000-4000-8000-000000000001';
 c uuid; invite uuid;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);
 perform public.submit_feedback(m,true,4,true,true,'private A');
 perform public.submit_feedback(m,true,4,true,true,'retry');
 if (select x->>'status' from jsonb_array_elements(public.my_matches()) x where x->>'id'=m::text) <> 'confirmed' then raise exception 'Completed too early'; end if;
 perform set_config('request.jwt.claim.sub',b::text,true);
 if exists(select 1 from public.meetup_feedback where user_id=a) then raise exception 'Peer feedback leaked'; end if;
 perform public.submit_feedback(m,true,5,true,true,'private B');
 if (select x->>'status' from jsonb_array_elements(public.my_matches()) x where x->>'id'=m::text) is distinct from 'completed' then raise exception 'Missing completion'; end if;

 perform public.submit_feedback('30000000-0000-4000-8000-000000000002',false,null,null,null,'');
 perform public.submit_feedback('30000000-0000-4000-8000-000000000003',false,null,null,null,'');
 perform public.submit_feedback('30000000-0000-4000-8000-000000000004',true,4,true,true,'');
 perform set_config('request.jwt.claim.sub',a::text,true);
 perform public.submit_feedback('30000000-0000-4000-8000-000000000002',true,4,true,true,'');
 perform public.submit_feedback('30000000-0000-4000-8000-000000000003',false,null,null,null,'');
 perform public.submit_feedback('30000000-0000-4000-8000-000000000004',true,4,true,true,'');
 perform public.vote_connection('30000000-0000-4000-8000-000000000004',false);
 perform set_config('request.jwt.claim.sub',b::text,true);
 perform public.vote_connection('30000000-0000-4000-8000-000000000004',true);
 if public.my_connections()<>'[]' then raise exception 'Decline ignored'; end if;
 perform public.vote_connection(m,true);
 if public.my_connections()<>'[]' then raise exception 'Early connection'; end if;
 perform set_config('request.jwt.claim.sub',a::text,true);
 if exists(select 1 from public.connection_votes where user_id=b) then raise exception 'Peer vote leaked'; end if;
 perform public.vote_connection(m,true);
 c:=(public.my_connections()->0->>'id')::uuid;
 if c is null then raise exception 'Missing connection'; end if;
 perform set_config('request.jwt.claim.sub','40000000-0000-4000-8000-000000000001',true);
 if public.my_connections()<>'[]' then raise exception 'Third-party connection disclosure'; end if;
 begin
   perform public.set_connection_contact(c,'unrelated');
   raise exception 'Unauthorized mutation succeeded';
 exception when raise_exception then
   if sqlerrm<>'Connection unavailable' then raise; end if;
 end;
 perform set_config('request.jwt.claim.sub',a::text,true);
 perform public.set_connection_contact(c,'handle A');
 perform set_config('request.jwt.claim.sub',b::text,true);
 if public.my_connections()::text like '%handle A%' then raise exception 'Contact visible before consent'; end if;
 perform public.set_connection_contact(c,'handle B');
 if public.my_connections()->0->>'shared_contact' is distinct from 'handle A' then raise exception 'Mutual share missing'; end if;
 perform public.set_connection_contact(c,'');
 perform set_config('request.jwt.claim.sub',a::text,true);
 if public.my_connections()->0->>'shared_contact' is not null then raise exception 'Withdrawal failed'; end if;
 invite:=public.invite_connection(c,now()+interval '1 day');
 perform set_config('request.jwt.claim.sub',b::text,true);
 if public.respond_match(invite,true)<>'confirmed' then raise exception 'Repeat invitation failed'; end if;
 perform public.block_student(a);
 if public.my_connections()<>'[]' then raise exception 'Blocked connection visible'; end if;
end $$;
reset role;
do $$ begin
 if (select status from public.matches where id='30000000-0000-4000-8000-000000000003')<>'no_show' then raise exception 'Missing no show'; end if;
 if not exists(select 1 from public.portal_activity where subject_id='30000000-0000-4000-8000-000000000002' and event='Attendance review') then raise exception 'Missing review'; end if;
 if (select status from public.matches where id='30000000-0000-4000-8000-000000000002')='completed' then raise exception 'Conflicting attendance awarded'; end if;
end $$;
rollback;
