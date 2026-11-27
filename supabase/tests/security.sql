-- Run as postgres after applying migrations. Roll back all fixtures.
begin;
do $$ begin
if has_table_privilege('authenticated','public.profiles','UPDATE') then raise exception 'Unsafe profile updates'; end if;
if has_function_privilege('authenticated','public.compatibility(uuid,uuid)','EXECUTE') then raise exception 'Compatibility oracle exposed'; end if;
if has_function_privilege('authenticated','public.run_scheduled_jobs()','EXECUTE') then raise exception 'Job exposed'; end if;
if (select count(*) from public.conversation_cards)<60 then raise exception 'Missing cards'; end if;
if exists(select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and c.relname in ('profiles','matches','match_participants','meetup_feedback','reports','blocked_users') and not c.relrowsecurity) then raise exception 'RLS missing'; end if;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001',true);
do $$ begin
if public.is_admin() then raise exception 'Unexpected administrator'; end if;
begin perform public.my_matches(); raise exception 'Unexpected match access'; exception when others then if sqlerrm <> 'Approved student required' then raise; end if; end;
begin perform public.admin_student('00000000-0000-0000-0000-000000000002','approved',true); raise exception 'Unauthorized call succeeded'; exception when others then if sqlerrm<>'Forbidden' then raise; end if; end;
end $$;
rollback;
