begin;
insert into auth.users(id,email) values('a0000000-0000-4000-8000-000000000001','access@example.invalid');
set local role authenticated;
select set_config('request.jwt.claim.sub','a0000000-0000-4000-8000-000000000001',true);
do $$ begin
 begin perform public.create_profile(null,'Fixture','IT',2,true,true); raise exception 'Unexpected access';
 exception when others then if sqlerrm <> 'Verified email required' then raise; end if; end;
end $$;
reset role;
update auth.users set email_confirmed_at=now(),last_sign_in_at=now() where id='a0000000-0000-4000-8000-000000000001';
set local role authenticated;
select public.create_profile(null,'Fixture','IT',2,true,true);
do $$ begin
 if not exists(select from public.profiles where id=auth.uid() and verification='approved' and role='student' and active and not onboarding_complete) then raise exception 'Student provisioning failed'; end if;
 if exists(select from public.portal_activity) then raise exception 'Student can read audit'; end if;
end $$;
reset role;
update public.profiles set role='admin' where id=auth.uid();
set local role authenticated;
do $$ begin
 if (select count(distinct event) from public.portal_activity where actor_id=auth.uid() and event in ('Email verified','Signed in','Profile'))<>3 then raise exception 'Admin feed missing events'; end if;
end $$;
rollback;
