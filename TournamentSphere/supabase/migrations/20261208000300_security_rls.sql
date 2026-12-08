-- =============================================================================
-- Authorization helpers + Row Level Security
-- Writes to entries/matches/games/rallies/payments/ledger happen ONLY through
-- SECURITY DEFINER functions, so those tables get read policies only.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Helpers (SECURITY DEFINER so they can be used inside policies without
-- recursive RLS evaluation)
-- ---------------------------------------------------------------------------
create or replace function public.has_role(p_role public.app_role)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select p_role = any (roles) from public.profiles where id = auth.uid()), false)
$$;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select public.has_role('admin')
$$;

-- organizer, co-organizer or platform admin
create or replace function public.can_manage_tournament(p_tournament uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (
         exists (select 1 from public.tournaments t
                  where t.id = p_tournament and t.organizer_id = auth.uid())
      or exists (select 1 from public.tournament_staff s
                  where s.tournament_id = p_tournament and s.user_id = auth.uid()
                    and s.role = 'co_organizer')
      or public.is_admin())
$$;

-- managers plus assigned scorers
create or replace function public.can_score_tournament(p_tournament uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.can_manage_tournament(p_tournament)
      or exists (select 1 from public.tournament_staff s
                  where s.tournament_id = p_tournament and s.user_id = auth.uid()
                    and s.role = 'scorer')
$$;

-- Readable by the caller? Public/unlisted non-draft tournaments are readable by
-- anyone (including anon). Private ones only by staff and participants.
create or replace function public.can_view_tournament(p_tournament uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.tournaments t
     where t.id = p_tournament
       and (
             (t.status <> 'draft' and t.visibility in ('public', 'unlisted'))
          or public.can_score_tournament(t.id)
          or (t.status <> 'draft' and auth.uid() is not null and exists (
                select 1 from public.entries e
                  join public.tournament_events ev on ev.id = e.event_id
                 where ev.tournament_id = t.id
                   and auth.uid() in (e.player1_id, e.player2_id, e.created_by)))
       ))
$$;

create or replace function public.event_tournament(p_event uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select tournament_id from public.tournament_events where id = p_event
$$;

-- ---------------------------------------------------------------------------
-- Enable RLS everywhere
-- ---------------------------------------------------------------------------
alter table public.profiles                  enable row level security;
alter table public.sports                    enable row level security;
alter table public.venues                    enable row level security;
alter table public.tournaments               enable row level security;
alter table public.tournament_staff          enable row level security;
alter table public.tournament_events         enable row level security;
alter table public.entries                   enable row level security;
alter table public.matches                   enable row level security;
alter table public.match_games               enable row level security;
alter table public.rallies                   enable row level security;
alter table public.organizer_payout_accounts enable row level security;
alter table public.payments                  enable row level security;
alter table public.refunds                   enable row level security;
alter table public.webhook_events            enable row level security;  -- no policies: service role only
alter table public.ledger_entries            enable row level security;
alter table public.platform_settings         enable row level security;  -- no policies: service role only

-- profiles: public columns readable by all (column grants hide phone/DOB)
create policy profiles_read   on public.profiles for select using (true);
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- sports: read-only catalogue
create policy sports_read on public.sports for select using (active or public.is_admin());

-- venues
create policy venues_read   on public.venues for select using (true);
create policy venues_insert on public.venues for insert to authenticated
  with check (created_by = auth.uid() and (public.has_role('organizer') or public.is_admin()));
create policy venues_update on public.venues for update to authenticated
  using (created_by = auth.uid() or public.is_admin());

-- tournaments
create policy tournaments_read on public.tournaments for select
  using (public.can_view_tournament(id));
create policy tournaments_insert on public.tournaments for insert to authenticated
  with check (organizer_id = auth.uid() and public.has_role('organizer'));
create policy tournaments_update on public.tournaments for update to authenticated
  using (public.can_manage_tournament(id) and status not in ('completed', 'cancelled'))
  with check (public.can_manage_tournament(id));
create policy tournaments_delete on public.tournaments for delete to authenticated
  using (organizer_id = auth.uid() and status = 'draft');

-- staff
create policy staff_read on public.tournament_staff for select to authenticated
  using (user_id = auth.uid() or public.can_manage_tournament(tournament_id));
create policy staff_insert on public.tournament_staff for insert to authenticated
  with check (exists (select 1 from public.tournaments t
                       where t.id = tournament_id and t.organizer_id = auth.uid()));
create policy staff_delete on public.tournament_staff for delete to authenticated
  using (exists (select 1 from public.tournaments t
                  where t.id = tournament_id and t.organizer_id = auth.uid()));

-- events
create policy events_read on public.tournament_events for select
  using (public.can_view_tournament(tournament_id));
create policy events_insert on public.tournament_events for insert to authenticated
  with check (public.can_manage_tournament(tournament_id)
              and exists (select 1 from public.tournaments t where t.id = tournament_id
                           and t.status in ('draft', 'registration_open')));
create policy events_update on public.tournament_events for update to authenticated
  using (public.can_manage_tournament(tournament_id) and status = 'open')
  with check (public.can_manage_tournament(tournament_id));
create policy events_delete on public.tournament_events for delete to authenticated
  using (public.can_manage_tournament(tournament_id) and status = 'open'
         and not exists (select 1 from public.entries e where e.event_id = tournament_events.id
                          and e.status in ('pending_payment', 'confirmed', 'waitlisted')));

-- entries: confirmed entries are public (draw sheets); own entries and
-- managers see all statuses.
create policy entries_read on public.entries for select using (
     (status = 'confirmed' and public.can_view_tournament(public.event_tournament(event_id)))
  or auth.uid() in (player1_id, player2_id, created_by)
  or public.can_manage_tournament(public.event_tournament(event_id)));

-- matches / games / rallies: public with the tournament
create policy matches_read on public.matches for select
  using (public.can_view_tournament(public.event_tournament(event_id)));
create policy match_games_read on public.match_games for select
  using (exists (select 1 from public.matches m where m.id = match_id
                  and public.can_view_tournament(public.event_tournament(m.event_id))));
create policy rallies_read on public.rallies for select
  using (exists (select 1 from public.matches m where m.id = match_id
                  and public.can_view_tournament(public.event_tournament(m.event_id))));

-- payout accounts: owner + admin
create policy payout_read on public.organizer_payout_accounts for select to authenticated
  using (organizer_id = auth.uid() or public.is_admin());
create policy payout_insert on public.organizer_payout_accounts for insert to authenticated
  with check (organizer_id = auth.uid() and public.has_role('organizer'));
create policy payout_update on public.organizer_payout_accounts for update to authenticated
  using (organizer_id = auth.uid()) with check (organizer_id = auth.uid());

-- payments / refunds / ledger: payer and tournament managers
create policy payments_read on public.payments for select to authenticated
  using (payer_id = auth.uid() or public.can_manage_tournament(tournament_id));
create policy refunds_read on public.refunds for select to authenticated
  using (exists (select 1 from public.payments p where p.id = payment_id
                  and (p.payer_id = auth.uid() or public.can_manage_tournament(p.tournament_id))));
create policy ledger_read on public.ledger_entries for select to authenticated
  using (public.can_manage_tournament(tournament_id));
