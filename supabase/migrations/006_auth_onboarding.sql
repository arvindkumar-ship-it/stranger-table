-- Persistent private drafts; only owner can read or write. No role or verification mutation.
 alter table public.profiles add column institutional_email boolean not null default false;
create table public.onboarding_drafts(user_id uuid primary key references public.profiles on delete cascade, data jsonb not null default '{}' check(jsonb_typeof(data)='object' and octet_length(data::text)<=16000), updated_at timestamptz not null default now());
alter table public.onboarding_drafts enable row level security;
revoke all on public.onboarding_drafts from anon,authenticated;
grant select,insert,update,delete on public.onboarding_drafts to authenticated;
create policy own_draft on public.onboarding_drafts for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create or replace function public.create_profile(p_college uuid,p_name text,p_department text,p_year int,p_adult boolean,p_terms boolean) returns void language plpgsql security definer set search_path='' as $$
declare domain text; institutional boolean; begin
select lower(split_part(email,'@',2)) into domain from auth.users where id=auth.uid() and email_confirmed_at is not null;
if domain is null or domain='' then raise exception 'Verified email required'; end if;
if not exists(select 1 from public.colleges where id=p_college and active) then raise exception 'Invalid college'; end if;
if p_adult is distinct from true or p_terms is distinct from true or length(trim(p_department)) not between 1 and 100 then raise exception 'Invalid registration'; end if;
select exists(select 1 from public.colleges c cross join lateral unnest(c.email_domains) d where c.id=p_college and lower(trim(d))=domain) into institutional;
insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted,institutional_email) values(auth.uid(),p_college,trim(p_name),trim(p_department),p_year,p_adult,p_terms,institutional) on conflict(id) do nothing;
end $$;
