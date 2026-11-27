-- Additive migration: existing colleges, profiles and match history remain intact.
begin;
insert into public.colleges(id,name,email_domains,active)
values ('9ea60000-0000-4000-8000-000000000001','Stranger Table Campus','{}',true)
on conflict (id) do nothing;
-- Legacy signature retained, but client-supplied campus IDs are ignored.
create or replace function public.create_profile(p_college uuid,p_name text,p_department text,p_year int,p_adult boolean,p_terms boolean) returns void language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from auth.users where id=auth.uid() and email_confirmed_at is not null) then raise exception 'Verified email required'; end if;
 if p_adult is distinct from true or p_terms is distinct from true or coalesce(length(trim(p_name)),0) not between 1 and 100 or coalesce(length(trim(p_department)),0) not between 1 and 100 or p_year is null or p_year not between 1 and 8 then raise exception 'Invalid registration'; end if;
 if not exists(select 1 from public.colleges where id='9ea60000-0000-4000-8000-000000000001' and active) then raise exception 'Campus unavailable'; end if;
 insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted,institutional_email)
 values(auth.uid(),'9ea60000-0000-4000-8000-000000000001',trim(p_name),trim(p_department),p_year,true,true,false) on conflict(id) do nothing;
end $$;
revoke all on function public.create_profile(uuid,text,text,int,boolean,boolean) from public,anon;
grant execute on function public.create_profile(uuid,text,text,int,boolean,boolean) to authenticated;
create function public.public_platform_stats() returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('completed_meetups',(select count(*) from public.matches where status='completed'),'active_categories',(select count(*) from public.table_categories where active),'conversation_cards',(select count(*) from public.conversation_cards where active));
$$;
revoke all on function public.public_platform_stats() from public;
grant execute on function public.public_platform_stats() to anon,authenticated;
commit;
