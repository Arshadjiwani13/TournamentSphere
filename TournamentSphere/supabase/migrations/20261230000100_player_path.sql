-- =============================================================================
-- Player path: tournament details, partner lookup, my entries
-- =============================================================================

-- Everything the tournament screen needs in one call. Availability counts are
-- aggregates (no identities), so they can include other players' unpaid holds.
create or replace function public.tournament_details(p_tournament uuid)
returns jsonb language plpgsql stable security definer set search_path = public, extensions as $$
declare
  t      public.tournaments;
  v_out  jsonb;
begin
  select * into t from public.tournaments where id = p_tournament;
  if not found or not public.can_view_tournament(p_tournament) then
    raise exception 'NOT_FOUND: tournament' using errcode = 'P0002';
  end if;

  select jsonb_build_object(
    'tournament', jsonb_build_object(
      'id', t.id, 'name', t.name, 'description', t.description, 'status', t.status,
      'start_date', t.start_date, 'end_date', t.end_date,
      'registration_deadline', t.registration_deadline, 'banner_url', t.banner_url,
      'organizer_name', (select full_name from public.profiles where id = t.organizer_id)),
    'venue', (select jsonb_build_object(
      'name', v.name, 'address', v.address, 'city', v.city, 'pincode', v.pincode, 'courts', v.courts,
      'lat', st_y(v.location::geometry), 'lng', st_x(v.location::geometry))
      from public.venues v where v.id = t.venue_id),
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', e.id, 'category', e.category, 'name', e.name, 'format', e.format,
        'scoring_preset', e.scoring_preset, 'scoring_label', e.scoring ->> 'label',
        'entry_fee_paise', e.entry_fee_paise, 'max_entries', e.max_entries,
        'min_age', e.min_age, 'max_age', e.max_age, 'status', e.status,
        'players', (s.rules -> 'categories' -> e.category::text ->> 'players')::int,
        'gender_rule', s.rules -> 'categories' -> e.category::text ->> 'gender',
        'category_label', s.rules -> 'categories' -> e.category::text ->> 'label',
        'confirmed', c.confirmed, 'held', c.held, 'waitlisted', c.waitlisted,
        'spots_left', greatest(e.max_entries - c.confirmed - c.held, 0))
        order by e.created_at, e.name)
      from public.tournament_events e
      join public.sports s on s.id = t.sport_id
      cross join lateral (
        select count(*) filter (where x.status = 'confirmed')::int       as confirmed,
               count(*) filter (where x.status = 'pending_payment')::int as held,
               count(*) filter (where x.status = 'waitlisted')::int      as waitlisted
          from public.entries x where x.event_id = e.id) c
      where e.tournament_id = t.id), '[]'::jsonb),
    'my_entries', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', en.id, 'event_id', en.event_id, 'status', en.status,
        'payment_due_at', en.payment_due_at, 'can_pay', en.created_by = auth.uid(),
        'partner_name', (select full_name from public.profiles p
                          where p.id = case when en.player1_id = auth.uid() then en.player2_id
                                            else en.player1_id end)))
      from public.entries en
      join public.tournament_events e on e.id = en.event_id
      where e.tournament_id = t.id and auth.uid() is not null
        and auth.uid() in (en.player1_id, en.player2_id, en.created_by)
        and en.status in ('pending_payment', 'confirmed', 'waitlisted')), '[]'::jsonb)
  ) into v_out;
  return v_out;
end $$;

-- Exact phone match only (no search), returns name + gender, for picking a
-- doubles partner. Accepts "+91 98765 43210", "9876543210", "919876543210".
create or replace function public.find_player_by_phone(p_phone text)
returns table (id uuid, full_name text, gender public.gender)
language plpgsql stable security definer set search_path = public as $$
declare v_digits text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
begin
  if auth.uid() is null then raise exception 'AUTH_REQUIRED' using errcode = '42501'; end if;
  if length(v_digits) = 10 then v_digits := '91' || v_digits; end if;
  if length(v_digits) < 11 or length(v_digits) > 15 then
    raise exception 'INVALID_PHONE' using errcode = '22023';
  end if;
  return query
    select p.id, p.full_name, p.gender from public.profiles p
     where p.phone = v_digits and p.id <> auth.uid()
     limit 1;
end $$;

-- The caller's registrations across tournaments, newest first.
create or replace function public.my_entries()
returns table (entry_id uuid, status public.entry_status, payment_due_at timestamptz, can_pay boolean,
               event_id uuid, event_name text, category public.event_category, entry_fee_paise integer,
               tournament_id uuid, tournament_name text, tournament_status public.tournament_status,
               start_date date, end_date date, venue_name text, city text,
               partner_name text, payment_status public.payment_status, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  select en.id, en.status, en.payment_due_at, en.created_by = auth.uid(),
         e.id, e.name, e.category, e.entry_fee_paise,
         t.id, t.name, t.status, t.start_date, t.end_date, v.name, v.city,
         (select p.full_name from public.profiles p
           where p.id = case when en.player1_id = auth.uid() then en.player2_id else en.player1_id end),
         (select pm.status from public.payments pm where pm.entry_id = en.id
           order by pm.created_at desc limit 1),
         en.created_at
    from public.entries en
    join public.tournament_events e on e.id = en.event_id
    join public.tournaments t on t.id = e.tournament_id
    left join public.venues v on v.id = t.venue_id
   where auth.uid() is not null and auth.uid() in (en.player1_id, en.player2_id, en.created_by)
   order by en.created_at desc
$$;

grant execute on function public.tournament_details(uuid) to anon, authenticated;
grant execute on function public.find_player_by_phone(text), public.my_entries() to authenticated;
