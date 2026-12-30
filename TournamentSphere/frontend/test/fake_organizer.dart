import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tournament_sphere/features/organizer/data/organizer_repository.dart';
import 'package:tournament_sphere/features/organizer/domain/organizer_models.dart';

import 'fake_backend.dart';

class _T {
  _T(this.id, this.d, this.venueName, this.city, this.courts);
  final String id;
  final TournamentDraft d;
  final String venueName;
  final String city;
  final int courts;
  String status = 'draft';
  final events = <_E>[];
  final staff = <StaffMember>[];
  int collected = 0;
}

class _E {
  _E(this.id, this.d);
  final String id;
  final EventDraft d;
  String status = 'open';
  final entries = <AdminEntry>[];
  final matches = <AdminMatch>[];
}

/// In-memory organizer backend applying the same key rules as the database.
class FakeOrganizer implements OrganizerRepository {
  FakeOrganizer(this.backend);
  final FakeBackend backend;
  final _ts = <String, _T>{};
  final venues = <VenueOption>[];
  PayoutAccount? payout;
  final calls = <String>[];

  _T _t(String id) => _ts[id]!;
  _E _e(String eventId) => _ts.values.expand((t) => t.events).firstWhere((e) => e.id == eventId);
  _T _owner(String eventId) => _ts.values.firstWhere((t) => t.events.any((e) => e.id == eventId));

  // ---- test helpers
  void verifyKyc() => payout = PayoutAccount(legalName: payout!.legalName, kycStatus: 'verified', upiVpa: payout!.upiVpa);
  void addEntries(String tournamentId, int eventIndex, List<String> names, {String status = 'confirmed'}) {
    final e = _t(tournamentId).events[eventIndex];
    for (final n in names) {
      e.entries.add(AdminEntry(id: 'en${e.entries.length + 1}-${e.id}', status: status, name: n, phones: ['9198765${(e.entries.length + 10000).toString().substring(0, 5)}']));
    }
    if (e.d.feeRupees > 0 && status == 'confirmed') _t(tournamentId).collected += e.d.feePaise * names.length;
  }
  String get lastId => _ts.keys.last;

  @override
  Future<void> becomeOrganizer() async { calls.add('become'); backend.grantRole('organizer'); }

  @override
  Future<List<OrganizedTournament>> myTournaments() async => [
        for (final t in _ts.values)
          OrganizedTournament(id: t.id, name: t.d.name, status: t.status, startDate: t.d.startDate, endDate: t.d.endDate,
              venueName: t.venueName, city: t.city, eventCount: t.events.length,
              confirmed: t.events.fold(0, (n, e) => n + e.entries.where((x) => x.status == 'confirmed').length)),
      ];

  @override
  Future<List<VenueOption>> myVenues() async => List.of(venues);

  @override
  Future<String> createTournament(TournamentDraft d) async {
    final p = d.problem;
    if (p != null) throw PostgrestException(message: 'INVALID: $p');
    final id = 't${_ts.length + 1}';
    var venueName = '', city = '', courts = 4;
    if (d.newVenue != null) {
      venueName = d.newVenue!.name; city = d.newVenue!.city; courts = d.newVenue!.courts;
      venues.add(VenueOption(id: 'v${venues.length + 1}', name: venueName, city: city, courts: courts));
    } else {
      final v = venues.firstWhere((x) => x.id == d.venueId);
      venueName = v.name; city = v.city; courts = v.courts ?? 4;
    }
    final t = _T(id, d, venueName, city, courts);
    for (final (i, e) in d.events.indexed) {
      t.events.add(_E('$id-e$i', e));
    }
    _ts[id] = t;
    calls.add('create:${d.name}:${d.events.length}:${d.newVenue?.lat},${d.newVenue?.lng}');
    return id;
  }

  @override
  Future<AdminView> admin(String id) async {
    final t = _t(id);
    final needsKyc = t.events.any((e) => e.d.feeRupees > 0);
    final fee = (t.collected * 0.05).round(), gst = (fee * 0.18).round();
    return AdminView(
      id: id, name: t.d.name, status: t.status, startDate: t.d.startDate, endDate: t.d.endDate, deadline: t.d.deadline,
      venueName: t.venueName, venueCity: t.city, courts: t.courts, kycStatus: payout?.kycStatus ?? 'not_started', needsKyc: needsKyc,
      events: [
        for (final e in t.events)
          AdminEvent(id: e.id, name: e.d.name, category: e.d.category, format: e.d.format, status: e.status, feePaise: e.d.feePaise,
              maxEntries: e.d.maxEntries, entries: List.of(e.entries), matches: List.of(e.matches)),
      ],
      staff: List.of(t.staff),
      money: Money(collected: t.collected, platformFee: fee, gst: gst, payable: t.collected - fee - gst),
    );
  }

  @override
  Future<void> openRegistration(String id) async {
    final t = _t(id);
    if (t.events.any((e) => e.d.feeRupees > 0) && payout?.kycStatus != 'verified') {
      throw const PostgrestException(message: 'KYC_REQUIRED: organizer payout account must be verified', code: '55000');
    }
    t.status = 'registration_open';
  }

  @override
  Future<void> closeRegistration(String id) async => _t(id).status = 'registration_closed';

  @override
  Future<void> cancelTournament(String id, String reason) async { calls.add('cancel:$reason'); _t(id).status = 'cancelled'; }

  @override
  Future<void> setSeed(String entryId, int? seed) async {
    for (final e in _ts.values.expand((t) => t.events)) {
      final i = e.entries.indexWhere((x) => x.id == entryId);
      if (i >= 0) {
        final x = e.entries[i];
        e.entries[i] = AdminEntry(id: x.id, status: x.status, name: x.name, seed: seed, phones: x.phones);
      }
    }
  }

  @override
  Future<void> generateDraw(String eventId) async {
    final t = _owner(eventId), e = _e(eventId);
    if (t.status != 'registration_closed' && t.status != 'in_progress') {
      throw const PostgrestException(message: 'INVALID_STATE: close registration before generating the draw', code: '55000');
    }
    final c = e.entries.where((x) => x.status == 'confirmed').toList()
      ..sort((a, b) => (a.seed ?? 99).compareTo(b.seed ?? 99));
    if (c.length < 2) throw const PostgrestException(message: 'NOT_ENOUGH_ENTRIES: need at least 2', code: '55000');
    e.matches..clear()..addAll([
      AdminMatch(id: '${e.id}-sf1', round: 1, position: 1, status: 'scheduled', roundLabel: 'Semi-final', sideA: c[0].name, sideB: c.last.name),
      if (c.length >= 4) AdminMatch(id: '${e.id}-sf2', round: 1, position: 2, status: 'scheduled', roundLabel: 'Semi-final', sideA: c[1].name, sideB: c[2].name),
      AdminMatch(id: '${e.id}-f', round: 2, position: 1, status: 'pending', roundLabel: 'Final'),
    ]);
    e.status = 'draw_published';
  }

  @override
  Future<void> assignCourt(String matchId, String court) async {
    for (final e in _ts.values.expand((t) => t.events)) {
      final i = e.matches.indexWhere((m) => m.id == matchId);
      if (i >= 0) {
        final m = e.matches[i];
        e.matches[i] = AdminMatch(id: m.id, round: m.round, position: m.position, status: m.status, roundLabel: m.roundLabel,
            court: court, sideA: m.sideA, sideB: m.sideB);
      }
    }
  }

  @override
  Future<StaffMember> addStaff(String tournamentId, String phone, {String role = 'scorer'}) async {
    final name = backend.nameForPhone(phone);
    if (name == null) throw const PostgrestException(message: 'PLAYER_NOT_FOUND: no account with that number yet', code: 'P0002');
    final s = StaffMember(userId: backend.idForPhone(phone)!, name: name, role: role);
    _t(tournamentId).staff..removeWhere((x) => x.userId == s.userId)..add(s);
    return s;
  }

  @override
  Future<void> removeStaff(String tournamentId, String userId) async => _t(tournamentId).staff.removeWhere((s) => s.userId == userId);

  @override
  Future<PayoutAccount?> payoutAccount() async => payout;

  @override
  Future<void> savePayout(PayoutDraft d) async =>
      payout = PayoutAccount(legalName: d.legalName, kycStatus: 'pending', upiVpa: d.upiVpa, panLast4: d.panLast4);
}
