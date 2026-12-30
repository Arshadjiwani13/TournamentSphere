-- =============================================================================
-- Organizer screens: my tournaments, one-call management view, staff by phone
-- =============================================================================

-- Tournaments the caller runs (organizer or co-organizer), newest first.
create or replace function public.my_organized_tournaments()
returns table (id uuid, name text, status public.tournament_status, start_date date, end_date date,
               venue_name text, city text, event_count int, confirmed int, pending int, role text)
language sql stable security definer set search_path = public as $$
  select t.id, t.name, t.status, t.start_date, t.end_date, v.name, v.city,
         (select count(*) from public.tournament_events e where e.tournament_id = t.id)::int,
         (select count(*) from public.entries en join public.tournament_events e on e.id = en.event_id
           where e.tournament_id = t.id and en.status = 'confirmed')::int,
         (select count(*) from public.entries en join public.tournament_events e on e.id = en.event_id
           where e.tournament_id = t.id and en.status = 'pending_payment')::int,
         case when t.organizer_id = auth.uid() then 'organizer' else 'co_organizer' end
    from public.tournaments t
    left join public.venues v on v.id = t.venue_id
   where auth.uid() is not null
     and (t.organizer_id = auth.uid()
          or exists (select 1 from public.tournament_staff s
                      where s.tournament_id = t.id and s.user_id = auth.uid() and s.role = 'co_organizer'))
   order by t.start_date desc, t.created_at desc
$$;

-- Everything the management screen needs. Managers only (contains phone numbers).
create or replace function public.tournament_admin(p_tournament uuid)
returns jsonb language plpgsql stable security definer set search_path = public, extensions as $$
declare
  t      public.tournaments;
  v_out  jsonb;
begin
  select * into t from public.tournaments where id = p_tournament;
  if not found then raise exception 'NOT_FOUND: tournament' using errcode = 'P0002'; end if;
  if not public.can_manage_tournament(p_tournament) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'tournament', jsonb_build_object(
      'id', t.id, 'name', t.name, 'description', t.description, 'status', t.status, 'visibility', t.visibility,
      'start_date', t.start_date, 'end_date', t.end_date, 'registration_deadline', t.registration_deadline,
      'platform_fee_bps', t.platform_fee_bps, 'is_owner', t.organizer_id = auth.uid()),
    'venue', (select jsonb_build_object('id', v.id, 'name', v.name, 'address', v.address, 'city', v.city,
                     'courts', v.courts, 'lat', st_y(v.location::geometry), 'lng', st_x(v.location::geometry))
                from public.venues v where v.id = t.venue_id),
    'kyc_status', coalesce((select a.kyc_status::text from public.organizer_payout_accounts a
                             where a.organizer_id = t.organizer_id), 'not_started'),
    'needs_kyc', exists (select 1 from public.tournament_events e where e.tournament_id = t.id and e.entry_fee_paise > 0),
    'events', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', e.id, 'name', e.name, 'category', e.category, 'format', e.format,
        'scoring_preset', e.scoring_preset, 'scoring_label', e.scoring ->> 'label',
        'entry_fee_paise', e.entry_fee_paise, 'max_entries', e.max_entries,
        'min_age', e.min_age, 'max_age', e.max_age, 'status', e.status,
        'entries', coalesce((
          select jsonb_agg(jsonb_build_object(
            'id', en.id, 'status', en.status, 'seed', en.seed, 'created_at', en.created_at,
            'name', public.entry_display_name(en.id),
            'phones', (select jsonb_agg(p.phone order by p.id = en.player1_id desc)
                         from public.profiles p where p.id in (en.player1_id, en.player2_id)))
            order by en.seed nulls last, en.created_at)
          from public.entries en
          where en.event_id = e.id and en.status in ('confirmed', 'pending_payment', 'waitlisted')), '[]'::jsonb),
        'matches', coalesce((
          select jsonb_agg(jsonb_build_object(
            'id', m.id, 'round', m.round, 'position', m.position, 'status', m.status, 'court', m.court,
            'round_label', public.round_label(e.format, m.round,
                             (select max(x.round) from public.matches x where x.event_id = e.id)),
            'side_a', public.entry_display_name(m.entry_a), 'side_b', public.entry_display_name(m.entry_b),
            'games_a', m.games_a, 'games_b', m.games_b,
            'winner_side', case when m.winner_entry is null then null
                                when m.winner_entry = m.entry_a then 'a' else 'b' end)
            order by m.round, m.position)
          from public.matches m where m.event_id = e.id), '[]'::jsonb))
        order by e.created_at, e.name)
      from public.tournament_events e where e.tournament_id = t.id), '[]'::jsonb),
    'staff', coalesce((
      select jsonb_agg(jsonb_build_object('user_id', s.user_id, 'role', s.role, 'name', p.full_name)
                       order by s.created_at)
        from public.tournament_staff s join public.profiles p on p.id = s.user_id
       where s.tournament_id = t.id), '[]'::jsonb),
    'money', (select jsonb_build_object(
                'collected',         coalesce(sum(amount_paise) filter (where account = 'player_payment'), 0),
                'platform_fee',      coalesce(-sum(amount_paise) filter (where account = 'platform_fee'), 0),
                'platform_fee_gst',  coalesce(-sum(amount_paise) filter (where account = 'platform_fee_gst'), 0),
                'refunded',          coalesce(-sum(amount_paise) filter (where account = 'refund'), 0),
                'organizer_payable', coalesce(-sum(amount_paise) filter (where account = 'organizer_payable'), 0))
                from public.ledger_entries where tournament_id = t.id),
    'refunds_pending', (select count(*) from public.refunds r join public.payments p on p.id = r.payment_id
                         where p.tournament_id = t.id and r.status in ('requested', 'processing'))
  ) into v_out;
  return v_out;
end $$;

-- Add (or change the role of) a scorer / co-organizer by exact phone number.
create or replace function public.add_staff_by_phone(p_tournament uuid, p_phone text, p_role public.staff_role default 'scorer')
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_digits text := regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g');
  p public.profiles;
begin
  if not exists (select 1 from public.tournaments t where t.id = p_tournament
                  and (t.organizer_id = auth.uid() or public.is_admin())) then
    raise exception 'FORBIDDEN: only the organizer can change staff' using errcode = '42501';
  end if;
  if length(v_digits) = 10 then v_digits := '91' || v_digits; end if;
  if length(v_digits) < 11 or length(v_digits) > 15 then
    raise exception 'INVALID_PHONE' using errcode = '22023';
  end if;
  select * into p from public.profiles where phone = v_digits;
  if not found then
    raise exception 'PLAYER_NOT_FOUND: no account with that number yet' using errcode = 'P0002';
  end if;
  insert into public.tournament_staff (tournament_id, user_id, role, added_by)
  values (p_tournament, p.id, p_role, auth.uid())
  on conflict (tournament_id, user_id) do update set role = excluded.role;
  return jsonb_build_object('user_id', p.id, 'name', p.full_name, 'role', p_role);
end $$;

grant execute on function public.my_organized_tournaments(), public.tournament_admin(uuid),
  public.add_staff_by_phone(uuid, text, public.staff_role) to authenticated;
