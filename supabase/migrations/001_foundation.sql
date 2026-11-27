-- Foundation: private profiles and administrator-controlled college directory.
create table public.colleges(id uuid primary key default gen_random_uuid(), name text not null unique, email_domains text[] not null default '{}', active boolean not null default true, created_at timestamptz not null default now());
create table public.profiles(id uuid primary key references auth.users on delete cascade, college_id uuid not null references public.colleges, display_name text not null check(length(display_name) between 1 and 100), department text not null, academic_year int not null check(academic_year between 1 and 8), bio text not null default '' check(length(bio)<=500), role text not null default 'student' check(role in ('student','admin')), verification text not null default 'pending' check(verification in ('pending','approved','rejected')), active boolean not null default true, adult_confirmed boolean not null check(adult_confirmed), terms_accepted boolean not null check(terms_accepted), created_at timestamptz not null default now(), updated_at timestamptz not null default now());
alter table public.colleges enable row level security;
alter table public.profiles enable row level security;
create policy college_directory on public.colleges for select to anon, authenticated using(active);
create policy own_profile on public.profiles for select to authenticated using(id=auth.uid());
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
create function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin' and active and verification='approved') $$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;
create policy admin_read_profiles on public.profiles for select to authenticated using(public.is_admin());
create function public.create_profile(p_college uuid,p_name text,p_department text,p_year int,p_adult boolean,p_terms boolean) returns void language plpgsql security definer set search_path='' as $$ begin
if auth.uid() is null or not exists(select 1 from auth.users where id=auth.uid() and email_confirmed_at is not null) then raise exception 'Verified email required'; end if;
if not exists(select 1 from public.colleges where id=p_college and active) then raise exception 'Invalid college'; end if;
insert into public.profiles(id,college_id,display_name,department,academic_year,adult_confirmed,terms_accepted) values(auth.uid(),p_college,p_name,p_department,p_year,p_adult,p_terms); end $$;
revoke all on function public.create_profile(uuid,text,text,int,boolean,boolean) from public;
grant execute on function public.create_profile(uuid,text,text,int,boolean,boolean) to authenticated;
