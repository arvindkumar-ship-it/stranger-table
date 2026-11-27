-- Integration test for an isolated Supabase test database; fixtures are rolled back.
begin;
insert into auth.users(id,email,email_confirmed_at) values ('10000000-0000-0000-0000-000000000001','fixture-a@example.invalid',now()),('10000000-0000-0000-0000-000000000002','fixture-b@example.invalid',now());
insert into public.colleges(id,name) values('20000000-0000-0000-0000-000000000001','Integration fixture campus');
insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted,verification,onboarding_complete) values ('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','Fixture A','IT',2,true,true,'approved',true),('10000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000001','Fixture B','CSE',3,true,true,'approved',true);
insert into public.meetup_locations(college_id,name) values('20000000-0000-0000-0000-000000000001','Fixture public cafe');
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000001',true);
select public.request_match((select id from public.table_categories where slug='chai'),now()+interval '1 day',30,'interest');
do $$ begin if public.my_matches()<>'[]'::jsonb then raise exception 'Fake match'; end if; end $$;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000002',true);
select public.request_match((select id from public.table_categories where slug='chai'),now()+interval '1 day',30,'interest');
do $$ declare m jsonb:=public.my_matches()->0; begin if m is null or m->>'status'<>'pending' or m->'profile'<>'null'::jsonb then raise exception 'Anonymous match failed'; end if; if public.respond_match((m->>'id')::uuid,true)<>'partially_accepted' then raise exception 'First acceptance failed'; end if; if public.my_matches()->0->'profile'<>'null'::jsonb then raise exception 'Premature reveal'; end if; end $$;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000001',true);
do $$ declare m jsonb:=public.my_matches()->0; begin if public.respond_match((m->>'id')::uuid,true)<>'confirmed' then raise exception 'Confirmation failed'; end if; if public.my_matches()->0->'profile'->>'display_name' is distinct from 'Fixture B' then raise exception 'Reveal failed'; end if; if exists(select 1 from public.profiles where id='10000000-0000-0000-0000-000000000002') then raise exception 'Raw profile access'; end if; end $$;
rollback;
