begin;
-- Admin location changes share the scheduling lock and preserve historical rows.
create function public.admin_save_location(p_id uuid,p_name text,p_description text,p_active boolean) returns uuid language plpgsql security definer set search_path='' as $$
declare cid uuid; result uuid; mid uuid; begin
 perform public.schedule_lock();
 if not public.is_admin() then raise exception 'Forbidden'; end if;
 if coalesce(length(trim(p_name)),0) not between 2 and 100 or p_description is null or length(p_description)>500 or p_active is null then raise exception 'Invalid location'; end if;
 select college_id into cid from public.profiles where id=auth.uid();
 if p_id is null then insert into public.meetup_locations(college_id,name,description,active) values(cid,trim(p_name),trim(p_description),p_active) returning id into result;
 else update public.meetup_locations set name=trim(p_name),description=trim(p_description),active=p_active where id=p_id and college_id=cid returning id into result; if result is null then raise exception 'Location not found'; end if; end if;
 if not p_active then for mid in update public.matches set status='cancelled' where location_id=result and status in ('pending','partially_accepted','confirmed') and starts_at>now() returning id loop perform public.notify_match(mid,'match_cancelled','Your approved location is unavailable. Request a new table.'); end loop; end if;
 return result;
end $$;
revoke all on function public.admin_save_location(uuid,text,text,boolean) from public,anon;
grant execute on function public.admin_save_location(uuid,text,text,boolean) to authenticated;
revoke insert,update,delete on public.meetup_locations from authenticated;
-- Match read access must also enforce current eligibility, not only participation.
alter function public.my_matches() rename to my_matches_internal;
revoke all on function public.my_matches_internal() from public,anon,authenticated;
create function public.my_matches() returns jsonb language plpgsql stable security definer set search_path='' as $$ begin
 if not public.eligible(auth.uid()) then raise exception 'Approved student required'; end if;
 return public.my_matches_internal();
end $$;
revoke all on function public.my_matches() from public,anon;
grant execute on function public.my_matches() to authenticated;
-- Prevent suspended/unapproved students from obtaining new stranger-photo links.
create or replace function public.can_view_avatar(p_path text) returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid()::text=split_part(p_path,'/',1) or (public.eligible(auth.uid()) and exists(select 1 from public.match_participants a join public.match_participants b using(match_id) join public.matches m on m.id=a.match_id join public.profiles p on p.id=b.user_id where a.user_id=auth.uid() and b.user_id<>a.user_id and public.eligible(b.user_id) and p.photo_path=p_path and a.accepted_at is not null and b.accepted_at is not null and m.status in ('confirmed','completed','no_show') and not public.is_blocked(a.user_id,b.user_id)))
$$;
commit;
