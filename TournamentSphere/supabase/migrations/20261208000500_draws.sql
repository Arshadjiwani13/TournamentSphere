-- =============================================================================
-- Draw generation
--  * Knockout: bracket size = next power of two; standard seeding placement
--    (1 v N, 2 at the opposite end, ...); byes go to the top seeds; byes are
--    auto-advanced. Unseeded entries are placed randomly.
--  * Round robin: circle (Berger) method, every entry meets every other once.
-- =============================================================================

-- Standard bracket order: for size 8 -> {1,8,4,5,2,7,3,6}
create or replace function public.bracket_order(p_size int)
returns int[] language plpgsql immutable as $$
declare
  v_order int[] := array[1, 2];
  v_next  int[];
  v_n     int := 2;
  s       int;
begin
  if p_size < 2 or (p_size & (p_size - 1)) <> 0 then
    raise exception 'bracket size must be a power of two >= 2';
  end if;
  while v_n < p_size loop
    v_n := v_n * 2;
    v_next := '{}';
    foreach s in array v_order loop
      v_next := v_next || s || (v_n + 1 - s);
    end loop;
    v_order := v_next;
  end loop;
  return v_order;
end $$;

-- Moves a decided match's winner into the next match slot.
create or replace function public._advance_winner(p_match uuid)
returns void language plpgsql security definer set search_path = public as $$
declare
  m   public.matches;
  nx  public.matches;
begin
  select * into m from public.matches where id = p_match;
  if m.winner_entry is null then return; end if;

  if m.next_match_id is null then
    -- Final (or round-robin match): close the event when nothing is left to play.
    if not exists (select 1 from public.matches x
                    where x.event_id = m.event_id
                      and x.status in ('pending', 'scheduled', 'live')) then
      update public.tournament_events set status = 'completed' where id = m.event_id;
      update public.tournaments t set status = 'completed'
       where t.id = (select tournament_id from public.tournament_events where id = m.event_id)
         and not exists (select 1 from public.tournament_events e
                          where e.tournament_id = t.id and e.status not in ('completed', 'cancelled'));
    end if;
    return;
  end if;

  select * into nx from public.matches where id = m.next_match_id for update;
  if m.next_slot = 'a' then
    update public.matches set entry_a = m.winner_entry where id = nx.id;
  else
    update public.matches set entry_b = m.winner_entry where id = nx.id;
  end if;
  update public.matches
     set status = 'scheduled'
   where id = nx.id and status = 'pending' and entry_a is not null and entry_b is not null;
end $$;

create or replace function public.generate_draw(p_event uuid)
returns setof public.matches language plpgsql security definer set search_path = public as $$
declare
  ev        public.tournament_events;
  t         public.tournaments;
  v_ids     uuid[];
  v_n       int;
  v_size    int;
  v_rounds  int;
  v_order   int[];
  v_r       int;
  v_p       int;
  v_a       uuid;
  v_b       uuid;
  v_mid     uuid;
  v_list    uuid[];
  v_half    int;
  v_pos     int;
  i         int;
begin
  select * into ev from public.tournament_events where id = p_event for update;
  if not found then raise exception 'NOT_FOUND: event' using errcode = 'P0002'; end if;
  select * into t from public.tournaments where id = ev.tournament_id;

  if not public.can_manage_tournament(t.id) then
    raise exception 'FORBIDDEN' using errcode = '42501';
  end if;
  if t.status not in ('registration_closed', 'in_progress') then
    raise exception 'INVALID_STATE: close registration before generating the draw' using errcode = '55000';
  end if;
  if ev.status not in ('open', 'draw_published') then
    raise exception 'INVALID_STATE: event is %', ev.status using errcode = '55000';
  end if;
  if exists (select 1 from public.matches m where m.event_id = p_event
              and m.status in ('live', 'completed', 'walkover', 'retired')) then
    raise exception 'DRAW_LOCKED: matches have already been played' using errcode = '55000';
  end if;

  delete from public.matches where event_id = p_event;  -- regenerate safely before play

  -- Seeded entries first (by seed), then unseeded in random order.
  select array_agg(id order by seed nulls last, random()) into v_ids
    from public.entries where event_id = p_event and status = 'confirmed';
  v_n := coalesce(array_length(v_ids, 1), 0);
  if v_n < 2 then
    raise exception 'NOT_ENOUGH_ENTRIES: need at least 2 confirmed entries' using errcode = '55000';
  end if;

  if ev.format = 'knockout' then
    v_size := 2;
    while v_size < v_n loop v_size := v_size * 2; end loop;
    v_rounds := round(log(2, v_size))::int;
    v_order := public.bracket_order(v_size);

    -- Create the whole tree from the final backwards so next_match_id is known.
    create temp table if not exists _draw_slots (round int, position int, id uuid) on commit drop;
    truncate _draw_slots;
    for v_r in reverse v_rounds .. 1 loop
      for v_p in 1 .. (v_size / (2 ^ v_r))::int loop
        insert into public.matches (event_id, round, position, next_match_id, next_slot, status)
        values (p_event, v_r, v_p,
                (select id from _draw_slots where round = v_r + 1 and position = (v_p + 1) / 2),
                case when v_r = v_rounds then null when v_p % 2 = 1 then 'a' else 'b' end,
                'pending')
        returning id into v_mid;
        insert into _draw_slots values (v_r, v_p, v_mid);
      end loop;
    end loop;

    -- Fill round 1. Label k > n means a bye.
    for v_p in 1 .. v_size / 2 loop
      v_a := case when v_order[2 * v_p - 1] <= v_n then v_ids[v_order[2 * v_p - 1]] end;
      v_b := case when v_order[2 * v_p]     <= v_n then v_ids[v_order[2 * v_p]]     end;
      select id into v_mid from _draw_slots where round = 1 and position = v_p;
      if v_a is not null and v_b is not null then
        update public.matches set entry_a = v_a, entry_b = v_b, status = 'scheduled' where id = v_mid;
      else
        update public.matches
           set entry_a = v_a, entry_b = v_b, status = 'bye',
               winner_entry = coalesce(v_a, v_b), completed_at = now(), result_note = 'bye'
         where id = v_mid;
        perform public._advance_winner(v_mid);
      end if;
    end loop;

  else
    -- Round robin (circle method). Pad odd counts with a null "bye".
    v_list := v_ids;
    if v_n % 2 = 1 then v_list := v_list || null::uuid; end if;
    v_half := array_length(v_list, 1) / 2;
    v_pos := 0;
    for v_r in 1 .. array_length(v_list, 1) - 1 loop
      for i in 1 .. v_half loop
        v_a := v_list[i];
        v_b := v_list[array_length(v_list, 1) + 1 - i];
        if v_a is not null and v_b is not null then
          v_pos := v_pos + 1;
          insert into public.matches (event_id, round, position, entry_a, entry_b, status)
          values (p_event, v_r, v_pos, v_a, v_b, 'scheduled');
        end if;
      end loop;
      -- rotate all but the first element
      v_list := v_list[1:1] || v_list[array_length(v_list, 1):array_length(v_list, 1)]
                || v_list[2:array_length(v_list, 1) - 1];
    end loop;
  end if;

  update public.tournament_events set status = 'draw_published' where id = p_event;
  return query select * from public.matches where event_id = p_event order by round, position;
end $$;

-- Round-robin standings (wins, then game difference, then point difference).
-- Head-to-head tie-breaks per BWF regulations are a planned refinement.
create or replace function public.event_standings(p_event uuid)
returns table (entry_id uuid, played int, won int, lost int,
               games_won int, games_lost int, points_won int, points_lost int)
language sql stable security invoker set search_path = public as $$
  with sides as (
    select m.id, m.entry_a as entry, m.winner_entry, m.games_a as gw, m.games_b as gl, 'a' as side
      from public.matches m
     where m.event_id = p_event and m.status in ('completed', 'walkover', 'retired')
    union all
    select m.id, m.entry_b, m.winner_entry, m.games_b, m.games_a, 'b'
      from public.matches m
     where m.event_id = p_event and m.status in ('completed', 'walkover', 'retired')
  ), pts as (
    select s.entry, s.id,
           coalesce(sum(case when s.side = 'a' then g.points_a else g.points_b end), 0) as pw,
           coalesce(sum(case when s.side = 'a' then g.points_b else g.points_a end), 0) as pl
      from sides s left join public.match_games g on g.match_id = s.id
     group by s.entry, s.id
  )
  select e.id,
         count(s.id)::int,
         count(s.id) filter (where s.winner_entry = e.id)::int,
         count(s.id) filter (where s.winner_entry <> e.id)::int,
         coalesce(sum(s.gw), 0)::int, coalesce(sum(s.gl), 0)::int,
         coalesce(sum(p.pw), 0)::int, coalesce(sum(p.pl), 0)::int
    from public.entries e
    left join sides s on s.entry = e.id
    left join pts p on p.entry = e.id and p.id = s.id
   where e.event_id = p_event and e.status = 'confirmed'
   group by e.id
   order by 3 desc, (coalesce(sum(s.gw), 0) - coalesce(sum(s.gl), 0)) desc,
            (coalesce(sum(p.pw), 0) - coalesce(sum(p.pl), 0)) desc
$$;
