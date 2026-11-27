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


set local role authenticated;
do $$
declare a uuid:='10000000-0000-0000-0000-000000000001';
 b uuid:='10000000-0000-0000-0000-000000000002'; m uuid:='30000000-0000-4000-8000-000000000001'; card uuid; passport jsonb;
begin
 perform set_config('request.jwt.claim.sub',a::text,true);
 if (public.my_passport()->>'completed')::int<>0 then raise exception 'Unfinished table counted'; end if;
 if (select count(*) from public.conversation_cards where active)<60 or (select count(distinct category) from public.conversation_cards where active)<7 then raise exception 'Insufficient deck'; end if;
 select id into card from public.conversation_cards where active limit 1;
 perform public.set_favourite(card,true);
 perform public.set_favourite(card,true);
 if (select count(*) from public.favourite_cards)<>1 then raise exception 'Favourite save failed'; end if;
 perform public.submit_feedback(m,true,4,true,true,'');
 perform set_config('request.jwt.claim.sub',b::text,true);
 if exists(select 1 from public.favourite_cards) then raise exception 'Favourite exposed'; end if;
 perform public.submit_feedback(m,true,4,true,true,'');
 passport:=public.my_passport();
 if (passport->>'completed')::int is distinct from 1 or (passport->>'departments')::int<>1 or (passport->>'categories')::int<>1 then raise exception 'Incorrect progress'; end if;
 if (select count(*) from jsonb_array_elements(passport->'badges') x where (x->>'earned')::boolean)<>1 then raise exception 'Incorrect stamps'; end if;
 perform public.read_notification(null);
 if exists(select 1 from public.notifications where read_at is null) then raise exception 'Unread items remain'; end if;
 perform set_config('request.jwt.claim.sub',a::text,true);
 if not exists(select 1 from public.notifications where kind='achievement_unlocked' and read_at is null) then raise exception 'Other inbox modified'; end if;
 perform public.set_favourite(card,false);
 if exists(select 1 from public.favourite_cards) then raise exception 'Remove failed'; end if;
end $$;
reset role;
update public.matches set status='confirmed',starts_at=now()+interval '30 minutes',ends_at=now()+interval '1 hour' where id='30000000-0000-4000-8000-000000000001';
select public.run_scheduled_jobs();
select public.run_scheduled_jobs();
do $$ begin
 if (select count(*) from public.notifications where kind='meetup_reminder' and match_id='30000000-0000-4000-8000-000000000001')<>2 then raise exception 'Reminder duplication or omission'; end if;
end $$;
rollback;
