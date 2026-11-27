begin;
create function public.my_passport() returns jsonb
language sql stable security definer set search_path='' as $$
  with history as (
    select lower(trim(p.department)) as department, c.slug
    from public.match_participants me
    join public.matches m on m.id=me.match_id and m.status='completed'
    join public.match_participants other on other.match_id=m.id and other.user_id<>me.user_id
    join public.profiles p on p.id=other.user_id
    join public.table_categories c on c.id=m.category_id
    where me.user_id=auth.uid()
  ), totals as (
    select count(*) as completed, count(distinct department) as departments,
      count(distinct slug) filter(where slug in ('chai','deep','fun','founder','mystery','walk')) as categories,
      count(*) filter(where slug='chai') as chai from history
  ), badges as (
    select a.name,a.slug,a.description,goals.target,
      case goals.metric when 'departments' then t.departments when 'categories' then t.categories
        when 'chai' then t.chai else t.completed end as progress,
      u.achievement_id is not null as earned
    from public.achievements a
    join (values ('first-hello','completed',1),('social-butterfly','completed',5),
      ('beyond-borders','departments',3),('chai-enthusiast','chai',5),
      ('explorer','categories',6),('campus-connector','completed',20)) goals(slug,metric,target) using(slug)
    cross join totals t left join public.user_achievements u on u.achievement_id=a.id and u.user_id=auth.uid()
  )
  select jsonb_build_object('completed',t.completed,'departments',t.departments,'categories',t.categories,
    'badges',(select jsonb_agg(to_jsonb(b) order by b.target,b.name) from badges b))
  from totals t where exists(select 1 from public.profiles p where p.id=auth.uid() and p.active and p.role='student' and p.verification='approved')
$$;
revoke all on function public.my_passport() from public,anon;
grant execute on function public.my_passport() to authenticated;
create index if not exists notifications_user_time on public.notifications(user_id,created_at desc,id desc);
commit;
