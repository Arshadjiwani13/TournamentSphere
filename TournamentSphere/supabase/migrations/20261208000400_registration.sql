-- =============================================================================
-- Registration workflow
-- Error messages are prefixed with a stable CODE for the client to map.
-- =============================================================================

-- Self-service: any signed-in user can become an organizer.
create or replace function public.become_organizer()
returns public.app_role[] language plpgsql security definer set search_path = public as $$
declare v_roles public.app_role[];
begin
  if auth.uid() is null then
    raise exception 'AUTH_REQUIRED' using errcode = '42501';
  end if;
  update public.profiles
     set roles = (select array_agg(distinct r) from unnest(roles || '{organizer}'::public.app_role[]) r)
   where id = auth.uid()
  returning roles into v_roles;
  return v_roles;
end $$;

-- Own full profile including personal fields hidden from other users.
create or replace function public.get_my_profile()
returns public.profiles language sql stable security definer set search_path = public as $$
  select * from public.profiles where id = auth.uid()
$$;

-- Platform admin reviews organizer payout KYC.
create or replace function public.admin_set_kyc_status(p_organizer uuid, p_status public.kyc_status,
                                                       p_notes text default null)
returns public.organizer_payout_accounts language plpgsql security definer set search_path = public as $$
declare v_row public.organizer_payout_accounts;
begin
  if not public.is_admin() then
    raise exception 'FORBIDDEN: admin only' using errcode = '42501';
  end if;
  update public.organizer_payout_accounts
     set kyc_status = p_status, kyc_notes = p_notes,
         kyc_reviewed_by = auth.uid(), kyc_reviewed_at = now()
   where organizer_id = p_organizer
  returning * into v_row;
  if not found then
    raise exception 'NOT_FOUND: payout account' using errcode = 'P0002';
  end if;
  return v_row;
end $$;

-- Re-submitting payout details resets KYC to pending (organizer cannot self-verify).
create or replace function public.tg_payout_reset_kyc()
returns trigger language plpgsql as $$
begin
  if current_setting('role', true) = 'authenticated' then
    if tg_op = 'INSERT' then
      new.kyc_status := 'pending';
      new.kyc_reviewed_by := null; new.kyc_reviewed_at := null;
    elsif (new.legal_name, new.pan_last4, new.upi_vpa, new.bank_account_last4, new.ifsc, new.gstin)
          is distinct from
          (old.legal_name, old.pan_last4, old.upi_vpa, old.bank_account_last4, old.ifsc, old.gstin) then
      new.kyc_status := 'pending';
      new.kyc_reviewed_by := null; new.kyc_reviewed_at := null;
    end if;
  end if;
  return new;
end $$;
create trigger payout_reset_kyc before insert or update on public.organizer_payout_accounts
  for each row execute function public.tg_payout_reset_kyc();

-- ---------------------------------------------------------------------------
-- Tournament lifecycle
-- ---------------------------------------------------------------------------
create or replace function public.open_registration(p_tournament uuid)
returns public.tournaments language plpgsql security definer set search_path = public as $$
declare
  t public.tournaments;
begin
  select * into t from public.tournaments where id = p_tournament for update;
  if not found then raise exception 'NOT_FOUND: tournament' using errcode = 'P0002'; end if;
  if not public.can_manage_tournament(p_tournament) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if t.status not in ('draft', 'registration_closed') then
    raise exception 'INVALID_STATE: tournament is %', t.status using errcode = '55000';
  end if;
  if t.venue_id is null then
    raise exception 'VENUE_REQUIRED' using errcode = '55000';
  end if;
  if not exists (select 1 from public.tournament_events e where e.tournament_id = t.id) then
    raise exception 'EVENTS_REQUIRED: add at least one event' using errcode = '55000';
  end if;
  if t.start_date < current_date then
    raise exception 'INVALID_DATES: tournament start date is in the past' using errcode = '55000';
  end if;
  -- Compliance gate: paid events need a KYC-verified payout account.
  if exists (select 1 from public.tournament_events e
              where e.tournament_id = t.id and e.entry_fee_paise > 0)
     and not exists (select 1 from public.organizer_payout_accounts a
                      where a.organizer_id = t.organizer_id and a.kyc_status = 'verified') then
    raise exception 'KYC_REQUIRED: organizer payout account must be verified before paid registration opens'
      using errcode = '55000';
  end if;

  update public.tournaments set status = 'registration_open' where id = t.id returning * into t;
  return t;
end $$;

create or replace function public.close_registration(p_tournament uuid)
returns public.tournaments language plpgsql security definer set search_path = public as $$
declare t public.tournaments;
begin
  if not public.can_manage_tournament(p_tournament) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  update public.tournaments set status = 'registration_closed'
   where id = p_tournament and status = 'registration_open'
  returning * into t;
  if not found then
    raise exception 'INVALID_STATE: registration is not open' using errcode = '55000';
  end if;
  -- Unpaid holds lapse when registration closes.
  update public.entries e set status = 'expired', payment_due_at = null
    from public.tournament_events ev
   where ev.id = e.event_id and ev.tournament_id = p_tournament
     and e.status in ('pending_payment', 'waitlisted');
  return t;
end $$;

create or replace function public.cancel_tournament(p_tournament uuid, p_reason text)
returns public.tournaments language plpgsql security definer set search_path = public as $$
declare t public.tournaments;
begin
  if not public.can_manage_tournament(p_tournament) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  update public.tournaments set status = 'cancelled'
   where id = p_tournament and status not in ('completed', 'cancelled')
  returning * into t;
  if not found then raise exception 'INVALID_STATE' using errcode = '55000'; end if;

  update public.tournament_events set status = 'cancelled' where tournament_id = p_tournament;
  -- Every captured payment gets a full refund request.
  insert into public.refunds (payment_id, amount_paise, reason, requested_by)
  select p.id, p.amount_paise, 'tournament_cancelled: ' || coalesce(p_reason, ''), auth.uid()
    from public.payments p
   where p.tournament_id = p_tournament and p.status = 'captured'
     and not exists (select 1 from public.refunds r where r.payment_id = p.id);
  return t;
end $$;

-- ---------------------------------------------------------------------------
-- Entries
-- ---------------------------------------------------------------------------
create or replace function public._check_player_eligibility(p_player uuid, p_required text,
                                                           ev public.tournament_events,
                                                           p_ref_date date)
returns public.gender language plpgsql stable set search_path = public as $$
declare
  pr public.profiles;
  v_age int;
begin
  select * into pr from public.profiles where id = p_player;
  if not found then raise exception 'PLAYER_NOT_FOUND' using errcode = 'P0002'; end if;

  if p_required <> 'any' and pr.gender is null then
    raise exception 'PROFILE_INCOMPLETE: gender is required for this event' using errcode = '22023';
  end if;
  if p_required in ('male', 'female') and pr.gender::text <> p_required then
    raise exception 'INELIGIBLE: % event requires % players', ev.category, p_required using errcode = '22023';
  end if;

  if ev.min_age is not null or ev.max_age is not null then
    if pr.date_of_birth is null then
      raise exception 'PROFILE_INCOMPLETE: date of birth is required for age-restricted events'
        using errcode = '22023';
    end if;
    v_age := date_part('year', age(p_ref_date, pr.date_of_birth));
    if (ev.min_age is not null and v_age < ev.min_age)
       or (ev.max_age is not null and v_age > ev.max_age) then
      raise exception 'INELIGIBLE: age % outside %-%', v_age, coalesce(ev.min_age::text, '*'),
        coalesce(ev.max_age::text, '*') using errcode = '22023';
    end if;
  end if;
  return pr.gender;
end $$;

create or replace function public.register_entry(p_event uuid, p_partner uuid default null)
returns public.entries language plpgsql security definer set search_path = public as $$
declare
  ev        public.tournament_events;
  t         public.tournaments;
  v_cat     jsonb;
  v_uid     uuid := auth.uid();
  v_ref     date;
  g1        public.gender;
  g2        public.gender;
  v_active  int;
  v_hold    int;
  v_status  public.entry_status;
  v_entry   public.entries;
begin
  if v_uid is null then raise exception 'AUTH_REQUIRED' using errcode = '42501'; end if;

  -- Row lock on the event serialises concurrent registrations (capacity, duplicates).
  select * into ev from public.tournament_events where id = p_event for update;
  if not found then raise exception 'NOT_FOUND: event' using errcode = 'P0002'; end if;
  select * into t from public.tournaments where id = ev.tournament_id;

  if t.status <> 'registration_open' or ev.status <> 'open' then
    raise exception 'REGISTRATION_CLOSED' using errcode = '55000';
  end if;
  if t.registration_deadline is not null and now() > t.registration_deadline then
    raise exception 'REGISTRATION_CLOSED: deadline passed' using errcode = '55000';
  end if;

  select s.rules -> 'categories' -> ev.category::text into v_cat
    from public.sports s where s.id = t.sport_id;

  if (v_cat ->> 'players')::int = 2 and p_partner is null then
    raise exception 'PARTNER_REQUIRED: doubles events need a partner' using errcode = '22023';
  end if;
  if (v_cat ->> 'players')::int = 1 and p_partner is not null then
    raise exception 'INVALID_ENTRY: singles events take one player' using errcode = '22023';
  end if;
  if p_partner = v_uid then
    raise exception 'INVALID_ENTRY: partner must be a different player' using errcode = '22023';
  end if;

  v_ref := coalesce(ev.age_reference_date, t.start_date);
  g1 := public._check_player_eligibility(v_uid, case when v_cat ->> 'gender' = 'mixed' then 'any'
                                                     else v_cat ->> 'gender' end, ev, v_ref);
  if p_partner is not null then
    g2 := public._check_player_eligibility(p_partner, case when v_cat ->> 'gender' = 'mixed' then 'any'
                                                           else v_cat ->> 'gender' end, ev, v_ref);
  end if;
  if v_cat ->> 'gender' = 'mixed' then
    if g1 is null or g2 is null then
      raise exception 'PROFILE_INCOMPLETE: gender is required for mixed doubles' using errcode = '22023';
    end if;
    if not ((g1 = 'male' and g2 = 'female') or (g1 = 'female' and g2 = 'male')) then
      raise exception 'INELIGIBLE: mixed doubles needs one male and one female player' using errcode = '22023';
    end if;
  end if;

  if exists (select 1 from public.entries e
              where e.event_id = p_event
                and e.status in ('pending_payment', 'confirmed', 'waitlisted')
                and (e.player1_id in (v_uid, p_partner) or e.player2_id in (v_uid, p_partner))) then
    raise exception 'ALREADY_REGISTERED: a player is already entered in this event' using errcode = '23505';
  end if;

  select count(*) into v_active from public.entries
   where event_id = p_event and status in ('pending_payment', 'confirmed');

  if v_active >= ev.max_entries then
    v_status := 'waitlisted';
  elsif ev.entry_fee_paise > 0 then
    v_status := 'pending_payment';
  else
    v_status := 'confirmed';
  end if;

  select (value #>> '{}')::int into v_hold from public.platform_settings where key = 'payment_hold_minutes';

  insert into public.entries (event_id, player1_id, player2_id, created_by, status, payment_due_at)
  values (p_event, v_uid, p_partner, v_uid, v_status,
          case when v_status = 'pending_payment' then now() + make_interval(mins => coalesce(v_hold, 30)) end)
  returning * into v_entry;
  return v_entry;
end $$;

-- Moves the oldest waitlisted entries into free slots.
create or replace function public._promote_waitlist(p_event uuid)
returns integer language plpgsql security definer set search_path = public as $$
declare
  ev       public.tournament_events;
  v_free   int;
  v_hold   int;
  v_n      int := 0;
  r        record;
begin
  select * into ev from public.tournament_events where id = p_event;
  if not exists (select 1 from public.tournaments t where t.id = ev.tournament_id
                  and t.status = 'registration_open') then
    return 0;
  end if;
  select ev.max_entries - count(*) into v_free from public.entries
   where event_id = p_event and status in ('pending_payment', 'confirmed');
  select (value #>> '{}')::int into v_hold from public.platform_settings where key = 'payment_hold_minutes';

  for r in select id from public.entries
            where event_id = p_event and status = 'waitlisted'
            order by created_at, id limit greatest(v_free, 0) loop
    update public.entries
       set status = case when ev.entry_fee_paise > 0 then 'pending_payment'::public.entry_status
                         else 'confirmed'::public.entry_status end,
           payment_due_at = case when ev.entry_fee_paise > 0
                                 then now() + make_interval(mins => coalesce(v_hold, 30)) end
     where id = r.id;
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;

create or replace function public.withdraw_entry(p_entry uuid, p_reason text default null)
returns public.entries language plpgsql security definer set search_path = public as $$
declare
  e        public.entries;
  ev       public.tournament_events;
  v_mgr    boolean;
begin
  select * into e from public.entries where id = p_entry for update;
  if not found then raise exception 'NOT_FOUND: entry' using errcode = 'P0002'; end if;
  select * into ev from public.tournament_events where id = e.event_id for update;
  v_mgr := public.can_manage_tournament(ev.tournament_id);

  if not (v_mgr or auth.uid() in (e.player1_id, e.player2_id, e.created_by)) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if e.status not in ('pending_payment', 'confirmed', 'waitlisted') then
    raise exception 'INVALID_STATE: entry is %', e.status using errcode = '55000';
  end if;
  if ev.status <> 'open' then
    raise exception 'DRAW_PUBLISHED: withdrawals after the draw are handled as walkovers'
      using errcode = '55000';
  end if;

  update public.entries
     set status = case when v_mgr and auth.uid() not in (e.player1_id, e.player2_id, e.created_by)
                       then 'rejected'::public.entry_status else 'withdrawn'::public.entry_status end,
         payment_due_at = null, seed = null
   where id = p_entry returning * into e;

  -- Full refund request for any captured payment (refund policy is configurable later).
  insert into public.refunds (payment_id, amount_paise, reason, requested_by)
  select p.id, p.amount_paise, 'entry_withdrawn: ' || coalesce(p_reason, ''), auth.uid()
    from public.payments p
   where p.entry_id = p_entry and p.status = 'captured'
     and not exists (select 1 from public.refunds r where r.payment_id = p.id);

  perform public._promote_waitlist(e.event_id);
  return e;
end $$;

create or replace function public.set_entry_seed(p_entry uuid, p_seed smallint)
returns public.entries language plpgsql security definer set search_path = public as $$
declare e public.entries; ev public.tournament_events;
begin
  select * into e from public.entries where id = p_entry for update;
  if not found then raise exception 'NOT_FOUND: entry' using errcode = 'P0002'; end if;
  select * into ev from public.tournament_events where id = e.event_id;
  if not public.can_manage_tournament(ev.tournament_id) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if ev.status <> 'open' or e.status <> 'confirmed' then
    raise exception 'INVALID_STATE: only confirmed entries can be seeded before the draw'
      using errcode = '55000';
  end if;
  update public.entries set seed = p_seed where id = p_entry returning * into e;
  return e;
end $$;

-- Cron job: release unpaid holds and promote the waitlist.
create or replace function public.expire_unpaid_entries()
returns integer language plpgsql security definer set search_path = public as $$
declare v_n int; r record;
begin
  with expired as (
    update public.entries set status = 'expired', payment_due_at = null
     where status = 'pending_payment' and payment_due_at < now()
    returning event_id)
  select count(*) into v_n from expired;
  for r in select distinct e.event_id from public.entries e where e.status = 'waitlisted' loop
    perform public._promote_waitlist(r.event_id);
  end loop;
  return v_n;
end $$;

-- Organizer-only: contact numbers of registered players (personal data, minimal exposure).
create or replace function public.event_entry_contacts(p_event uuid)
returns table (entry_id uuid, status public.entry_status, player_id uuid, full_name text, phone text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.can_manage_tournament(public.event_tournament(p_event)) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  return query
    select e.id, e.status, p.id, p.full_name, p.phone
      from public.entries e
      join public.profiles p on p.id in (e.player1_id, e.player2_id)
     where e.event_id = p_event
     order by e.created_at;
end $$;
