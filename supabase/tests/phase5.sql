-- Run only in an isolated test project with migrations 001–008 applied.
begin;
do $$ begin
 if has_function_privilege('authenticated','public.my_matches_internal()','EXECUTE') then raise exception 'Internal match function exposed'; end if;
 if has_function_privilege('anon','public.my_matches()','EXECUTE') then raise exception 'Anonymous match function exposed'; end if;
 if has_table_privilege('authenticated','public.meetup_locations','UPDATE') then raise exception 'Direct location update exposed'; end if;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000099',true);
do $$ begin
 begin perform public.admin_save_location(null,'Unauthorized location','',true); raise exception 'Unexpected success'; exception when others then if sqlerrm <> 'Forbidden' then raise; end if; end;
 begin perform public.my_matches(); raise exception 'Unexpected success'; exception when others then if sqlerrm <> 'Approved student required' then raise; end if; end;
end $$;
rollback;
