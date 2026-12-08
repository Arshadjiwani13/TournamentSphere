-- =============================================================================
-- Discovery, read models, realtime, cron and privilege lockdown
-- =============================================================================

-- Card data for listings (security_invoker => caller's RLS applies)
create or replace view public.tournament_cards with (security_invoker = true) as
select t.id, t.name, t.sport_id, t.status, t.visibility, t.start_date, t.end_date,
       t.registration_deadline, t.banner_url, t.organizer_id,
       v.name as venue_name, v.city, v.location,
       (select min(e.entry_fee_paise) from public.tournament_events e where e.tournament_id = t.id) as min_fee_paise,
       (select count(*) from public.tournament_events e where e.tournament_id = t.id)              as event_count,
       (select count(*) from public.entries en join public.tournament_events e on e.id = en.event_id
         where e.tournament_id = t.id and en.status = 'confirmed')                                as confirmed_entries
  from public.tournaments t
  left join public.venues v on v.id = t.venue_id;

-- "Tournaments near me": PostGIS radius search on venue location.
create or replace function public.nearby_tournaments(p_lat double precision, p_lng double precision,
                                                     p_radius_km integer default 25, p_limit integer default 20)
returns table (id uuid, name text, status public.tournament_status, start_date date, end_date date,
               venue_name text, city text, min_fee_paise integer, confirmed_entries bigint, distance_km numeric)
language sql stable security invoker set search_path = public, extensions as $$
  select c.id, c.name, c.status, c.start_date, c.end_date, c.venue_name, c.city,
         c.min_fee_paise, c.confirmed_entries,
         round((st_distance(c.location, st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography) / 1000)::numeric, 1)
    from public.tournament_cards c
   where c.visibility = 'public'
     and c.status in ('registration_open', 'registration_closed', 'in_progress')
     and c.end_date >= current_date
     and c.location is not null
     and st_dwithin(c.location, st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
                    least(greatest(p_radius_km, 1), 500) * 1000)
   order by c.location <-> st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography
   limit least(greatest(p_limit, 1), 100)
$$;

-- Realtime: live scoreboards and entry status (payment confirmation)
alter publication supabase_realtime add table public.matches, public.match_games, public.entries;

-- Cron: release unpaid holds every 5 minutes
create extension if not exists pg_cron;
select cron.schedule('expire-unpaid-entries', '*/5 * * * *', $$select public.expire_unpaid_entries()$$);

-- ---------------------------------------------------------------------------
-- Privileges. Supabase grants ALL on public tables to anon/authenticated by
-- default; tighten to exactly what the API should allow.
-- ---------------------------------------------------------------------------
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;

grant select on public.sports, public.venues, public.tournaments, public.tournament_events,
                public.entries, public.matches, public.match_games, public.rallies,
                public.tournament_cards
  to anon, authenticated;

-- profiles: personal columns (phone, date_of_birth, home_location) are hidden
grant select (id, full_name, gender, city, avatar_url, roles, created_at) on public.profiles to anon, authenticated;
grant update (full_name, gender, date_of_birth, city, home_location, avatar_url) on public.profiles to authenticated;

grant insert (id, name, address, city, state, pincode, location, courts) on public.venues to authenticated;
grant update (name, address, city, state, pincode, location, courts) on public.venues to authenticated;

grant insert (id, name, description, venue_id, start_date, end_date, registration_deadline,
              visibility, timezone, banner_url, sport_id) on public.tournaments to authenticated;
grant update (name, description, venue_id, start_date, end_date, registration_deadline,
              visibility, timezone, banner_url) on public.tournaments to authenticated;
grant delete on public.tournaments to authenticated;

grant select, insert, delete on public.tournament_staff to authenticated;

grant insert (id, tournament_id, category, name, format, scoring_preset, max_entries, entry_fee_paise,
              min_age, max_age, age_reference_date) on public.tournament_events to authenticated;
grant update (name, format, scoring_preset, max_entries, entry_fee_paise, min_age, max_age,
              age_reference_date, category) on public.tournament_events to authenticated;
grant delete on public.tournament_events to authenticated;

grant select on public.organizer_payout_accounts to authenticated;
grant insert (organizer_id, legal_name, pan_last4, upi_vpa, bank_account_last4, ifsc, gstin)
  on public.organizer_payout_accounts to authenticated;
grant update (legal_name, pan_last4, upi_vpa, bank_account_last4, ifsc, gstin)
  on public.organizer_payout_accounts to authenticated;

grant select on public.payments, public.refunds, public.ledger_entries to authenticated;

-- Functions: default EXECUTE to PUBLIC is revoked, then granted per audience.
revoke execute on all functions in schema public from public, anon, authenticated;

grant execute on function
  public.bracket_order(int),
  public.match_state(uuid),
  public.event_standings(uuid),
  public.nearby_tournaments(double precision, double precision, integer, integer),
  public.can_view_tournament(uuid), public.event_tournament(uuid),
  public.has_role(public.app_role), public.is_admin(),
  public.can_manage_tournament(uuid), public.can_score_tournament(uuid)
  to anon, authenticated;

grant execute on function
  public.become_organizer(), public.get_my_profile(),
  public.admin_set_kyc_status(uuid, public.kyc_status, text),
  public.open_registration(uuid), public.close_registration(uuid), public.cancel_tournament(uuid, text),
  public.register_entry(uuid, uuid), public.withdraw_entry(uuid, text),
  public.set_entry_seed(uuid, smallint), public.event_entry_contacts(uuid),
  public.generate_draw(uuid), public.assign_court(uuid, text, timestamptz),
  public.start_match(uuid, char), public.record_rally(uuid, char, int),
  public.undo_last_rally(uuid), public.record_walkover(uuid, char, text),
  public.prepare_entry_payment(uuid)
  to authenticated;

-- Trigger functions must stay executable for the roles that fire them.
grant execute on function public.tg_set_updated_at(), public.tg_event_resolve_scoring(),
  public.tg_payout_reset_kyc() to anon, authenticated;

-- Internal / payment functions: service_role only (Edge Functions, cron).
grant execute on all functions in schema public to service_role;

alter default privileges in schema public revoke execute on functions from public, anon, authenticated;
