-- =============================================================================
-- TournamentSphere — core schema (badminton-first, sport-plugin ready)
-- Supersedes database/schemas/*.sql from the original prototype.
-- Money is stored as integer paise. All timestamps are timestamptz.
-- =============================================================================

create extension if not exists postgis with schema extensions;

-- ---------------------------------------------------------------------------
-- Enumerations
-- ---------------------------------------------------------------------------
create type public.app_role          as enum ('player', 'organizer', 'admin');
create type public.gender            as enum ('male', 'female', 'other');
create type public.tournament_status as enum ('draft', 'registration_open', 'registration_closed',
                                              'in_progress', 'completed', 'cancelled');
create type public.visibility        as enum ('public', 'unlisted', 'private');
create type public.draw_format       as enum ('knockout', 'round_robin');
-- MS/WS/MD/WD/XD = BWF categories; OS/OD = open (any gender) singles/doubles for local events
create type public.event_category    as enum ('MS', 'WS', 'MD', 'WD', 'XD', 'OS', 'OD');
create type public.event_status      as enum ('open', 'draw_published', 'in_progress', 'completed', 'cancelled');
create type public.entry_status      as enum ('pending_payment', 'confirmed', 'waitlisted',
                                              'withdrawn', 'rejected', 'expired');
create type public.match_status      as enum ('pending', 'scheduled', 'live', 'completed',
                                              'walkover', 'retired', 'bye', 'cancelled');
create type public.staff_role        as enum ('co_organizer', 'scorer');

-- ---------------------------------------------------------------------------
-- Generic updated_at trigger
-- ---------------------------------------------------------------------------
create or replace function public.tg_set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- Profiles (1:1 with auth.users). Phone and DOB are personal data: they are
-- NOT readable by other users (column grants in the grants migration).
-- ---------------------------------------------------------------------------
create table public.profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  full_name      text not null default '' check (char_length(full_name) <= 120),
  phone          text unique,
  gender         public.gender,
  date_of_birth  date check (date_of_birth > date '1900-01-01'),
  city           text check (char_length(city) <= 80),
  home_location  extensions.geography(Point, 4326),
  avatar_url     text,
  roles          public.app_role[] not null default '{player}',
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.tg_set_updated_at();

-- Create a profile for every new auth user (phone OTP sign-up).
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, phone, full_name)
  values (new.id,
          nullif(new.phone, ''),
          coalesce(new.raw_user_meta_data ->> 'full_name', ''))
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Sport plugins: rules/UI/validations are data, so new sports need no new tables.
-- ---------------------------------------------------------------------------
create table public.sports (
  id             text primary key check (id ~ '^[a-z_]+$'),
  name           text not null,
  rules          jsonb not null,
  ui_components  jsonb not null default '{}',
  validations    jsonb not null default '[]',
  active         boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create trigger sports_updated_at before update on public.sports
  for each row execute function public.tg_set_updated_at();

-- Badminton (BWF Laws). 3x15 is the BWF standard from 4 Jan 2027; 3x21 stays an
-- approved alternate. Domestic organisers may choose either.
insert into public.sports (id, name, rules, ui_components, validations) values (
  'badminton', 'Badminton',
  $json${
    "default_scoring": "3x15",
    "scoring_presets": {
      "3x15": {"games_to_win": 2, "points_to_win": 15, "win_by": 2, "cap": 21, "interval_at": 8,
               "label": "Best of 3 games to 15 (BWF standard from 4 Jan 2027)"},
      "3x21": {"games_to_win": 2, "points_to_win": 21, "win_by": 2, "cap": 30, "interval_at": 11,
               "label": "Best of 3 games to 21 (BWF alternate)"},
      "1x21": {"games_to_win": 1, "points_to_win": 21, "win_by": 2, "cap": 30, "interval_at": 11,
               "label": "Single game to 21 (local / time-boxed events)"},
      "1x15": {"games_to_win": 1, "points_to_win": 15, "win_by": 2, "cap": 21, "interval_at": 8,
               "label": "Single game to 15 (local / time-boxed events)"}
    },
    "categories": {
      "MS": {"players": 1, "gender": "male",   "label": "Men's Singles"},
      "WS": {"players": 1, "gender": "female", "label": "Women's Singles"},
      "MD": {"players": 2, "gender": "male",   "label": "Men's Doubles"},
      "WD": {"players": 2, "gender": "female", "label": "Women's Doubles"},
      "XD": {"players": 2, "gender": "mixed",  "label": "Mixed Doubles"},
      "OS": {"players": 1, "gender": "any",    "label": "Open Singles"},
      "OD": {"players": 2, "gender": "any",    "label": "Open Doubles"}
    }
  }$json$::jsonb,
  '{"scoringInterface": "badminton_scoring_view", "bracketRenderer": "knockout_bracket", "statsDisplay": "badminton_player_stats"}',
  '[{"field": "court_count", "rule": "min:1", "errorMessage": "At least one court is required"}]'
);

-- ---------------------------------------------------------------------------
-- Venues (PostGIS geography for "near me" search)
-- ---------------------------------------------------------------------------
create table public.venues (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (char_length(name) between 2 and 120),
  address     text,
  city        text not null,
  state       text,
  pincode     text check (pincode ~ '^[1-9][0-9]{5}$'),
  location    extensions.geography(Point, 4326) not null,
  courts      smallint not null default 1 check (courts between 1 and 100),
  created_by  uuid references public.profiles (id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now()
);
create index venues_location_gix on public.venues using gist (location);

-- ---------------------------------------------------------------------------
-- Tournaments
-- ---------------------------------------------------------------------------
create table public.tournaments (
  id                     uuid primary key default gen_random_uuid(),
  organizer_id           uuid not null default auth.uid() references public.profiles (id),
  sport_id               text not null default 'badminton' references public.sports (id),
  name                   text not null check (char_length(name) between 3 and 120),
  description            text check (char_length(description) <= 4000),
  venue_id               uuid references public.venues (id),
  start_date             date not null,
  end_date               date not null,
  registration_deadline  timestamptz,
  status                 public.tournament_status not null default 'draft',
  visibility             public.visibility not null default 'public',
  timezone               text not null default 'Asia/Kolkata',
  currency               char(3) not null default 'INR' check (currency = 'INR'),
  -- Platform commission in basis points; set by the platform, not the organizer.
  platform_fee_bps       integer not null default 500 check (platform_fee_bps between 0 and 3000),
  banner_url             text,
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now(),
  constraint tournaments_dates_chk check (end_date >= start_date),
  constraint tournaments_deadline_chk
    check (registration_deadline is null
           or (registration_deadline at time zone 'Asia/Kolkata')::date <= start_date)
);
create index tournaments_status_idx    on public.tournaments (status, start_date);
create index tournaments_organizer_idx on public.tournaments (organizer_id);
create index tournaments_venue_idx     on public.tournaments (venue_id);
create trigger tournaments_updated_at before update on public.tournaments
  for each row execute function public.tg_set_updated_at();

-- Co-organizers and scorers per tournament
create table public.tournament_staff (
  tournament_id  uuid not null references public.tournaments (id) on delete cascade,
  user_id        uuid not null references public.profiles (id) on delete cascade,
  role           public.staff_role not null,
  added_by       uuid default auth.uid() references public.profiles (id),
  created_at     timestamptz not null default now(),
  primary key (tournament_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Events (e.g. "Men's Singles U-19") — the unit that gets a draw
-- ---------------------------------------------------------------------------
create table public.tournament_events (
  id                  uuid primary key default gen_random_uuid(),
  tournament_id       uuid not null references public.tournaments (id) on delete cascade,
  category            public.event_category not null,
  name                text not null check (char_length(name) between 2 and 80),
  format              public.draw_format not null default 'knockout',
  scoring_preset      text not null default '3x15',
  scoring             jsonb not null default '{}',   -- resolved from the preset by trigger
  max_entries         integer not null default 32 check (max_entries between 2 and 256),
  entry_fee_paise     integer not null default 0 check (entry_fee_paise between 0 and 10000000),
  min_age             smallint check (min_age between 4 and 100),
  max_age             smallint check (max_age between 4 and 100),
  age_reference_date  date,
  status              public.event_status not null default 'open',
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  unique (tournament_id, name),
  check (min_age is null or max_age is null or min_age <= max_age)
);
create index tournament_events_tournament_idx on public.tournament_events (tournament_id);
create trigger tournament_events_updated_at before update on public.tournament_events
  for each row execute function public.tg_set_updated_at();

-- Resolve scoring preset from the sport plugin; block fee/format edits once entries exist.
create or replace function public.tg_event_resolve_scoring()
returns trigger language plpgsql set search_path = public as $$
declare
  v_rules  jsonb;
begin
  select s.rules into v_rules
    from public.tournaments t join public.sports s on s.id = t.sport_id
   where t.id = new.tournament_id;

  if tg_op = 'INSERT' or new.scoring_preset is distinct from old.scoring_preset then
    if v_rules -> 'scoring_presets' -> new.scoring_preset is null then
      raise exception 'UNKNOWN_SCORING_PRESET: %', new.scoring_preset using errcode = '22023';
    end if;
    new.scoring := v_rules -> 'scoring_presets' -> new.scoring_preset;
  end if;

  if tg_op = 'UPDATE'
     and (new.entry_fee_paise is distinct from old.entry_fee_paise
          or new.format is distinct from old.format
          or new.category is distinct from old.category)
     and exists (select 1 from public.entries e
                  where e.event_id = new.id
                    and e.status in ('pending_payment', 'confirmed', 'waitlisted')) then
    raise exception 'EVENT_LOCKED: fee, format and category cannot change once entries exist'
      using errcode = '55000';
  end if;
  return new;
end $$;

-- ---------------------------------------------------------------------------
-- Entries (registrations). Singles: player2 null. Written only through RPCs.
-- ---------------------------------------------------------------------------
create table public.entries (
  id              uuid primary key default gen_random_uuid(),
  event_id        uuid not null references public.tournament_events (id) on delete cascade,
  player1_id      uuid not null references public.profiles (id),
  player2_id      uuid references public.profiles (id),
  created_by      uuid not null default auth.uid() references public.profiles (id),
  status          public.entry_status not null,
  seed            smallint check (seed > 0),
  payment_due_at  timestamptz,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  check (player2_id is null or player2_id <> player1_id)
);
create index entries_event_idx on public.entries (event_id, status);
create unique index entries_p1_active_uq on public.entries (event_id, player1_id)
  where status in ('pending_payment', 'confirmed', 'waitlisted');
create unique index entries_p2_active_uq on public.entries (event_id, player2_id)
  where status in ('pending_payment', 'confirmed', 'waitlisted') and player2_id is not null;
create unique index entries_seed_uq on public.entries (event_id, seed)
  where seed is not null and status = 'confirmed';
create trigger entries_updated_at before update on public.entries
  for each row execute function public.tg_set_updated_at();

create trigger tournament_events_scoring before insert or update on public.tournament_events
  for each row execute function public.tg_event_resolve_scoring();

-- ---------------------------------------------------------------------------
-- Matches, games, rally log
-- ---------------------------------------------------------------------------
create table public.matches (
  id             uuid primary key default gen_random_uuid(),
  event_id       uuid not null references public.tournament_events (id) on delete cascade,
  round          smallint not null check (round >= 1),
  position       smallint not null check (position >= 1),
  entry_a        uuid references public.entries (id),
  entry_b        uuid references public.entries (id),
  winner_entry   uuid references public.entries (id),
  next_match_id  uuid references public.matches (id) on delete set null,
  next_slot      char(1) check (next_slot in ('a', 'b')),
  status         public.match_status not null default 'pending',
  court          text,
  scheduled_at   timestamptz,
  started_at     timestamptz,
  completed_at   timestamptz,
  first_server   char(1) check (first_server in ('a', 'b')),
  serving_side   char(1) check (serving_side in ('a', 'b')),
  current_game   smallint not null default 1,
  games_a        smallint not null default 0,
  games_b        smallint not null default 0,
  result_note    text,
  version        integer not null default 0,
  updated_at     timestamptz not null default now(),
  unique (event_id, round, position),
  check (entry_a is null or entry_b is null or entry_a <> entry_b),
  check (winner_entry is null or winner_entry = entry_a or winner_entry = entry_b)
);
create index matches_event_idx on public.matches (event_id, round, position);
create trigger matches_updated_at before update on public.matches
  for each row execute function public.tg_set_updated_at();

create table public.match_games (
  match_id      uuid not null references public.matches (id) on delete cascade,
  game_no       smallint not null check (game_no between 1 and 5),
  points_a      smallint not null default 0 check (points_a >= 0),
  points_b      smallint not null default 0 check (points_b >= 0),
  winner_side   char(1) check (winner_side in ('a', 'b')),
  completed_at  timestamptz,
  primary key (match_id, game_no)
);

create table public.rallies (
  id           bigint generated always as identity primary key,
  match_id     uuid not null references public.matches (id) on delete cascade,
  game_no      smallint not null,
  winner_side  char(1) not null check (winner_side in ('a', 'b')),
  points_a     smallint not null,
  points_b     smallint not null,
  recorded_by  uuid default auth.uid(),
  recorded_at  timestamptz not null default now()
);
create index rallies_match_idx on public.rallies (match_id, id);
