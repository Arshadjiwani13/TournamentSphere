-- Local development seed (runs on `supabase db reset`). Fictional data only.

-- Demo organizer (not in the test OTP list; exists only to own demo tournaments)
insert into auth.users (instance_id, id, aud, role, phone, phone_confirmed_at,
                        raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', '00000000-0000-4000-a000-000000000001',
        'authenticated', 'authenticated', '919999100001', now(),
        '{"provider":"phone","providers":["phone"]}', '{"full_name":"Demo Organizer"}', now(), now());

update public.profiles set roles = '{player,organizer}', city = 'Pune'
 where id = '00000000-0000-4000-a000-000000000001';

insert into public.organizer_payout_accounts (organizer_id, legal_name, upi_vpa, kyc_status, kyc_reviewed_at)
values ('00000000-0000-4000-a000-000000000001', 'Demo Sports Club', 'demosports@okbank', 'verified', now());

insert into public.venues (id, name, address, city, state, pincode, location, courts, created_by) values
  ('00000000-0000-4000-b000-000000000001', 'Kharadi Shuttle Arena', 'Kharadi', 'Pune', 'Maharashtra', '411014',
   extensions.st_setsrid(extensions.st_makepoint(73.9348, 18.5515), 4326)::extensions.geography, 6,
   '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-b000-000000000002', 'Baner Badminton Hall', 'Baner', 'Pune', 'Maharashtra', '411045',
   extensions.st_setsrid(extensions.st_makepoint(73.7868, 18.5590), 4326)::extensions.geography, 4,
   '00000000-0000-4000-a000-000000000001'),
  ('00000000-0000-4000-b000-000000000003', 'Andheri Smash Centre', 'Andheri West', 'Mumbai', 'Maharashtra', '400053',
   extensions.st_setsrid(extensions.st_makepoint(72.8468, 19.1197), 4326)::extensions.geography, 8,
   '00000000-0000-4000-a000-000000000001');

insert into public.tournaments (id, organizer_id, name, description, venue_id, start_date, end_date,
                                registration_deadline, status) values
  ('00000000-0000-4000-c000-000000000001', '00000000-0000-4000-a000-000000000001',
   'Pune Winter Open 2027', 'Open ranking-style event. 3x15 scoring (BWF standard from Jan 2027).',
   '00000000-0000-4000-b000-000000000001', date '2027-01-23', date '2027-01-24',
   timestamptz '2027-01-20 23:59+05:30', 'registration_open'),
  ('00000000-0000-4000-c000-000000000002', '00000000-0000-4000-a000-000000000001',
   'Kharadi Community Doubles', 'Free weekend doubles for residents. Single game to 21.',
   '00000000-0000-4000-b000-000000000002', date '2027-02-06', date '2027-02-06',
   timestamptz '2027-02-04 23:59+05:30', 'registration_open'),
  ('00000000-0000-4000-c000-000000000003', '00000000-0000-4000-a000-000000000001',
   'Mumbai Corporate Badminton League', 'Inter-company round robin.',
   '00000000-0000-4000-b000-000000000003', date '2027-03-13', date '2027-03-14',
   null, 'registration_open');

insert into public.tournament_events (tournament_id, category, name, format, scoring_preset,
                                      max_entries, entry_fee_paise) values
  ('00000000-0000-4000-c000-000000000001', 'MS', 'Men''s Singles Open',   'knockout',    '3x15', 32, 50000),
  ('00000000-0000-4000-c000-000000000001', 'WS', 'Women''s Singles Open', 'knockout',    '3x15', 16, 50000),
  ('00000000-0000-4000-c000-000000000001', 'XD', 'Mixed Doubles Open',    'knockout',    '3x15', 16, 80000),
  ('00000000-0000-4000-c000-000000000002', 'OD', 'Open Doubles',          'knockout',    '1x21', 16, 0),
  ('00000000-0000-4000-c000-000000000003', 'OD', 'Corporate Doubles',     'round_robin', '3x21', 8,  150000);
