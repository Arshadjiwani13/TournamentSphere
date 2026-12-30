import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tournament_sphere/app.dart';
import 'package:tournament_sphere/features/auth/data/auth_repository.dart';
import 'package:tournament_sphere/features/auth/domain/profile.dart';
import 'package:tournament_sphere/features/organizer/data/organizer_repository.dart';
import 'package:tournament_sphere/features/payments/data/payment_service.dart';
import 'package:tournament_sphere/features/registration/data/registration_repository.dart';
import 'package:tournament_sphere/features/registration/domain/registration.dart';
import 'package:tournament_sphere/features/scoring/data/scoring_repository.dart';
import 'package:tournament_sphere/features/tournaments/domain/tournament_details.dart';

import 'fake_organizer.dart';
import 'fake_scoring.dart';
import 'fakes.dart';

class _Player {
  _Player(this.id, this.phone, this.name, this.gender, this.dob);
  List<String> roles = ['player'];
  final String id;
  final String phone;
  String name;
  Gender? gender;
  DateTime? dob;
}

class _Entry {
  _Entry(this.id, this.eventId, this.p1, this.p2, this.status, this.dueAt);
  final String id;
  final String eventId;
  final String p1;
  final String? p2;
  String status;
  DateTime? dueAt;
  String? paymentStatus;
}

/// In-memory stand-in for the Supabase backend that applies the same key rules
/// (gender eligibility, capacity, partner lookup, payment holds).
class FakeBackend extends FakeTournamentRepository
    implements AuthRepository, RegistrationRepository, PaymentService {
  FakeBackend({bool signedInAs2 = false, bool completeProfile = true}) {
    _players['919999000002'] = _Player('u2', '919999000002', completeProfile ? 'Arjun Mehta' : '',
        completeProfile ? Gender.male : null, completeProfile ? DateTime(1995, 3, 15) : null);
    _players['919999000003'] = _Player('u3', '919999000003', 'Bhavna Rao', Gender.female, DateTime(1996, 4, 2));
    _players['919999000004'] = _Player('u4', '919999000004', 'Diya Shah', Gender.female, DateTime(1997, 5, 9));
    if (signedInAs2) _uid = 'u2';
  }

  static const tid = 't1';
  final _players = <String, _Player>{};
  final _entries = <_Entry>[];
  final _auth = StreamController<String?>.broadcast();
  String? _uid;
  final sentOtps = <String>[];

  final events = <String, Map<String, Object?>>{
    'ms': {'name': "Men's Singles Open", 'category': 'MS', 'label': "Men's Singles", 'gender': 'male', 'players': 1, 'fee': 50000, 'max': 8},
    'xd': {'name': 'Mixed Doubles Open', 'category': 'XD', 'label': 'Mixed Doubles', 'gender': 'mixed', 'players': 2, 'fee': 0, 'max': 8},
  };

  _Player? _byId(String? id) => id == null ? null : _players.values.where((p) => p.id == id).firstOrNull;
  void signInAs(String phone) { _uid = _players[phone]!.id; _auth.add(_uid); }
  void grantRole(String role) => _byId(_uid)!.roles.add(role);
  String? nameForPhone(String digits) => _players[digits.length == 10 ? '91$digits' : digits]?.name;
  String? idForPhone(String digits) => _players[digits.length == 10 ? '91$digits' : digits]?.id;

  // ---------------- AuthRepository
  @override
  String? get currentUserId => _uid;
  @override
  Stream<String?> get userIdChanges => _auth.stream;
  @override
  Future<void> sendOtp(String phone) async => sentOtps.add(phone);
  @override
  Future<void> verifyOtp(String phone, String code) async {
    if (code != '123456') throw const AuthException('Token has expired or is invalid');
    final key = phone.replaceAll('+', '');
    _players.putIfAbsent(key, () => _Player('u${_players.length + 10}', key, '', null, null));
    _uid = _players[key]!.id;
    _auth.add(_uid);
  }
  @override
  Future<void> signOut() async { _uid = null; _auth.add(null); }
  @override
  Future<Profile> myProfile() async {
    final p = _byId(_uid)!;
    return Profile(id: p.id, fullName: p.name, phone: p.phone, gender: p.gender, dateOfBirth: p.dob, roles: List.of(p.roles));
  }
  @override
  Future<void> updateProfile({required String fullName, required Gender gender, required DateTime dateOfBirth}) async {
    final p = _byId(_uid)!;
    p..name = fullName..gender = gender..dob = dateOfBirth;
  }

  // ---------------- TournamentRepository.details
  @override
  Future<TournamentDetails> details(String tournamentId) async {
    int count(String ev, String st) => _entries.where((e) => e.eventId == ev && e.status == st).length;
    return TournamentDetails(
      id: tid, name: 'Pune Winter Open 2027', status: 'registration_open',
      startDate: DateTime(2027, 1, 23), endDate: DateTime(2027, 1, 24),
      description: 'Open ranking-style event.', organizerName: 'Priya Deshpande',
      venue: const VenueInfo(name: 'Kharadi Shuttle Arena', city: 'Pune', courts: 6),
      events: [
        for (final MapEntry(key: id, value: e) in events.entries)
          EventInfo(
            id: id, name: e['name']! as String, category: e['category']! as String, categoryLabel: e['label']! as String,
            format: 'knockout', feePaise: e['fee']! as int, maxEntries: e['max']! as int, players: e['players']! as int,
            genderRule: e['gender']! as String, status: 'open', scoringLabel: 'Best of 3 games to 15 (BWF standard from 4 Jan 2027)',
            confirmed: count(id, 'confirmed'), held: count(id, 'pending_payment'), waitlisted: count(id, 'waitlisted'),
            spotsLeft: (e['max']! as int) - count(id, 'confirmed') - count(id, 'pending_payment'),
          ),
      ],
      myEntries: [
        for (final en in _entries.where((x) => _uid != null && (x.p1 == _uid || x.p2 == _uid) &&
            const {'pending_payment', 'confirmed', 'waitlisted'}.contains(x.status)))
          MyEntryRef(id: en.id, eventId: en.eventId, status: en.status, paymentDueAt: en.dueAt, canPay: en.p1 == _uid,
              partnerName: _byId(en.p1 == _uid ? en.p2 : en.p1)?.name),
      ],
    );
  }

  // ---------------- RegistrationRepository
  @override
  Future<EntryResult> register(String eventId, {String? partnerId}) async {
    final me = _byId(_uid);
    if (me == null) throw const PostgrestException(message: 'AUTH_REQUIRED', code: '42501');
    final e = events[eventId]!;
    if (e['gender'] == 'male' && me.gender != Gender.male) {
      throw PostgrestException(message: 'INELIGIBLE: ${e['category']} event requires male players', code: '22023');
    }
    if (e['players'] == 2 && partnerId == null) throw const PostgrestException(message: 'PARTNER_REQUIRED: doubles events need a partner');
    final partner = _byId(partnerId);
    if (e['gender'] == 'mixed' && (partner == null || partner.gender == me.gender)) {
      throw const PostgrestException(message: 'INELIGIBLE: mixed doubles needs one male and one female player');
    }
    if (_entries.any((x) => x.eventId == eventId && x.status != 'withdrawn' && (x.p1 == me.id || x.p2 == me.id))) {
      throw const PostgrestException(message: 'ALREADY_REGISTERED: a player is already entered in this event');
    }
    final paid = (e['fee']! as int) > 0;
    final en = _Entry('e${_entries.length + 1}', eventId, me.id, partnerId, paid ? 'pending_payment' : 'confirmed',
        paid ? DateTime.now().add(const Duration(minutes: 30)) : null);
    _entries.add(en);
    return EntryResult(id: en.id, status: en.status, paymentDueAt: en.dueAt);
  }

  @override
  Future<PartnerCandidate?> findPartner(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final p = _players[digits.length == 10 ? '91$digits' : digits];
    if (p == null || p.id == _uid) return null;
    return PartnerCandidate(id: p.id, fullName: p.name, gender: p.gender?.name);
  }

  @override
  Future<List<MyEntry>> myEntries() async => [
        for (final en in _entries.reversed.where((x) => x.p1 == _uid || x.p2 == _uid))
          MyEntry(
            entryId: en.id, status: en.status, paymentDueAt: en.dueAt, canPay: en.p1 == _uid,
            eventName: events[en.eventId]!['name']! as String, feePaise: events[en.eventId]!['fee']! as int,
            tournamentId: tid, tournamentName: 'Pune Winter Open 2027', tournamentStatus: 'registration_open',
            startDate: DateTime(2027, 1, 23), endDate: DateTime(2027, 1, 24), venueName: 'Kharadi Shuttle Arena', city: 'Pune',
            partnerName: _byId(en.p1 == _uid ? en.p2 : en.p1)?.name, paymentStatus: en.paymentStatus,
          ),
      ];

  @override
  Future<void> withdraw(String entryId) async => _entries.firstWhere((e) => e.id == entryId)..status = 'withdrawn';

  // ---------------- PaymentService
  @override
  Future<PaymentOrder> createOrder(String entryId) async {
    final en = _entries.firstWhere((e) => e.id == entryId);
    if (en.status != 'pending_payment') throw const PostgrestException(message: 'NOT_PAYABLE: entry is confirmed');
    return PaymentOrder(orderId: 'order_mock_$entryId', amountPaise: events[en.eventId]!['fee']! as int,
        description: 'Pune Winter Open 2027 — ${events[en.eventId]!['name']}', mode: 'mock', payBy: en.dueAt);
  }

  @override
  Future<void> completeMockPayment(String orderId, {required bool success}) async {
    if (!success) return;
    final en = _entries.firstWhere((e) => orderId.endsWith(e.id));
    en..status = 'confirmed'..dueAt = null..paymentStatus = 'captured';
  }

  @override
  Future<bool> awaitConfirmation(String entryId, {Duration timeout = const Duration(seconds: 20)}) async =>
      _entries.firstWhere((e) => e.id == entryId).status == 'confirmed';
}

Widget appWith(FakeBackend b, {ScoringRepository? scoring, OrganizerRepository? organizer}) => TournamentSphereApp(
    repository: b, auth: b, registrations: b, payments: b, scoring: scoring ?? FakeScoring(),
    organizer: organizer ?? FakeOrganizer(b));
