-- Fix: an organizer creating a tournament with INSERT ... RETURNING (what the
-- app does to get the new id) was refused by RLS. The read policy only called
-- can_view_tournament(id), a STABLE function whose snapshot cannot yet see the
-- row being inserted. Checking organizer_id on the row itself covers new rows;
-- the function still covers staff, participants and the public.
drop policy if exists tournaments_read on public.tournaments;
create policy tournaments_read on public.tournaments for select
  using (organizer_id = auth.uid() or public.can_view_tournament(id));
