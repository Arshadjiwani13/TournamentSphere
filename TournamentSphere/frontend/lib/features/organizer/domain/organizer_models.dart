import 'package:equatable/equatable.dart';

int _int(Object? v) => (v as num?)?.toInt() ?? 0;
DateTime? _dt(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

// ---------------------------------------------------------------- inputs

/// Categories with player count and the default event name.
const categories = <String, (String label, int players)>{
  'MS': ("Men's Singles", 1), 'WS': ("Women's Singles", 1), 'MD': ("Men's Doubles", 2),
  'WD': ("Women's Doubles", 2), 'XD': ('Mixed Doubles', 2), 'OS': ('Open Singles', 1), 'OD': ('Open Doubles', 2),
};

const scoringPresets = <String, String>{
  '3x15': 'Best of 3 games to 15 (BWF standard from 4 Jan 2027)',
  '3x21': 'Best of 3 games to 21 (BWF alternate)',
  '1x21': 'Single game to 21 (quick local events)',
  '1x15': 'Single game to 15 (quick local events)',
};

/// Age groups as (min, max) ages on the tournament's start date.
const ageGroups = <String, (int?, int?)>{
  'Open (any age)': (null, null),
  'Under 11': (null, 10), 'Under 13': (null, 12), 'Under 15': (null, 14), 'Under 17': (null, 16), 'Under 19': (null, 18),
  '35 and over': (35, null), '45 and over': (45, null), '55 and over': (55, null),
};

/// City centres used when no exact coordinates are given.
const cityCentres = <String, (double, double)>{
  'Pune': (18.5204, 73.8567), 'Mumbai': (19.0760, 72.8777), 'Bengaluru': (12.9716, 77.5946),
  'Delhi': (28.6139, 77.2090), 'Hyderabad': (17.3850, 78.4867), 'Chennai': (13.0827, 80.2707),
  'Kolkata': (22.5726, 88.3639), 'Ahmedabad': (23.0225, 72.5714), 'Jaipur': (26.9124, 75.7873),
  'Nagpur': (21.1458, 79.0882), 'Nashik': (19.9975, 73.7898), 'Indore': (22.7196, 75.8577),
};

/// Parses "18.5513, 73.9466" (as copied from Google Maps). Null if invalid.
(double, double)? parseCoordinates(String text) {
  final m = RegExp(r'^\s*(-?\d{1,2}(?:\.\d+)?)\s*[, ]\s*(-?\d{1,3}(?:\.\d+)?)\s*$').firstMatch(text);
  if (m == null) return null;
  final lat = double.parse(m.group(1)!), lng = double.parse(m.group(2)!);
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;
  return (lat, lng);
}

/// Registration closes at 11:59 pm India time on [day].
String deadlineIso(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}T23:59:00+05:30';

String dateOnly(DateTime d) => deadlineIso(d).substring(0, 10);

class EventDraft extends Equatable {
  const EventDraft({required this.category, required this.name, this.format = 'knockout', this.scoringPreset = '3x15',
      this.maxEntries = 16, this.feeRupees = 0, this.ageGroup = 'Open (any age)'});
  final String category;
  final String name;
  final String format;
  final String scoringPreset;
  final int maxEntries;
  final int feeRupees;
  final String ageGroup;

  int get feePaise => feeRupees * 100;
  bool get isDoubles => (categories[category]?.$2 ?? 1) == 2;

  Map<String, Object?> toRow(String tournamentId, DateTime ageReference) {
    final (min, max) = ageGroups[ageGroup] ?? (null, null);
    return {
      'tournament_id': tournamentId, 'category': category, 'name': name.trim(), 'format': format,
      'scoring_preset': scoringPreset, 'max_entries': maxEntries, 'entry_fee_paise': feePaise,
      'min_age': min, 'max_age': max, if (min != null || max != null) 'age_reference_date': dateOnly(ageReference),
    };
  }

  @override
  List<Object?> get props => [category, name, format, scoringPreset, maxEntries, feeRupees, ageGroup];
}

class VenueDraft extends Equatable {
  const VenueDraft({required this.name, required this.city, required this.lat, required this.lng, this.address, this.pincode, this.courts = 4});
  final String name;
  final String city;
  final String? address;
  final String? pincode;
  final int courts;
  final double lat;
  final double lng;

  Map<String, Object?> toRow() => {
        'name': name.trim(), 'city': city.trim(), 'address': address?.trim(), 'pincode': pincode?.trim().isEmpty ?? true ? null : pincode!.trim(),
        'courts': courts, 'location': 'SRID=4326;POINT($lng $lat)',
      };

  @override
  List<Object?> get props => [name, city, address, pincode, courts, lat, lng];
}

class TournamentDraft extends Equatable {
  const TournamentDraft({required this.name, required this.startDate, required this.endDate, required this.deadline,
      required this.events, this.description, this.venueId, this.newVenue, this.unlisted = false});
  final String name;
  final String? description;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime deadline;
  final String? venueId;
  final VenueDraft? newVenue;
  final List<EventDraft> events;
  final bool unlisted;

  /// Null if valid, otherwise what to fix.
  String? get problem {
    if (name.trim().length < 3) return 'Give the tournament a name (at least 3 letters).';
    if (endDate.isBefore(startDate)) return 'The end date is before the start date.';
    if (deadline.isAfter(startDate)) return 'Registration must close on or before the start date.';
    if (venueId == null && newVenue == null) return 'Choose or add a venue.';
    if (events.isEmpty) return 'Add at least one event.';
    final names = events.map((e) => e.name.trim().toLowerCase()).toSet();
    if (names.length != events.length) return 'Each event needs a different name.';
    return null;
  }

  @override
  List<Object?> get props => [name, description, startDate, endDate, deadline, venueId, newVenue, events, unlisted];
}

class PayoutDraft extends Equatable {
  const PayoutDraft({required this.legalName, this.upiVpa, this.bankLast4, this.ifsc, this.panLast4, this.gstin});
  final String legalName;
  final String? upiVpa;
  final String? bankLast4;
  final String? ifsc;
  final String? panLast4;
  final String? gstin;

  static final _vpa = RegExp(r'^[a-zA-Z0-9._-]{2,255}@[a-zA-Z]{2,64}$');
  static final _ifsc = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');
  static final _pan4 = RegExp(r'^[0-9]{3}[A-Z]$');
  static final _gstin = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');

  String? get problem {
    if (legalName.trim().length < 2) return 'Enter the legal name that receives the money.';
    final hasUpi = (upiVpa ?? '').isNotEmpty, hasBank = (bankLast4 ?? '').isNotEmpty || (ifsc ?? '').isNotEmpty;
    if (!hasUpi && !hasBank) return 'Add a UPI ID or bank details.';
    if (hasUpi && !_vpa.hasMatch(upiVpa!)) return 'UPI ID looks wrong (e.g. clubname@okbank).';
    if (hasBank && (!RegExp(r'^\d{4}$').hasMatch(bankLast4 ?? '') || !_ifsc.hasMatch(ifsc ?? ''))) {
      return 'For a bank account give the last 4 digits and the IFSC (e.g. HDFC0001234).';
    }
    if ((panLast4 ?? '').isNotEmpty && !_pan4.hasMatch(panLast4!)) return 'PAN: last 4 characters, e.g. 432K.';
    if ((gstin ?? '').isNotEmpty && !_gstin.hasMatch(gstin!)) return 'GSTIN looks wrong (15 characters).';
    return null;
  }

  Map<String, Object?> toRow() => {
        'legal_name': legalName.trim(),
        'upi_vpa': (upiVpa ?? '').isEmpty ? null : upiVpa!.trim(),
        'bank_account_last4': (bankLast4 ?? '').isEmpty ? null : bankLast4,
        'ifsc': (ifsc ?? '').isEmpty ? null : ifsc,
        'pan_last4': (panLast4 ?? '').isEmpty ? null : panLast4,
        'gstin': (gstin ?? '').isEmpty ? null : gstin,
      };

  @override
  List<Object?> get props => [legalName, upiVpa, bankLast4, ifsc, panLast4, gstin];
}

// ---------------------------------------------------------------- read models

class OrganizedTournament extends Equatable {
  const OrganizedTournament({required this.id, required this.name, required this.status, required this.startDate,
      required this.endDate, this.venueName, this.city, this.eventCount = 0, this.confirmed = 0, this.pending = 0, this.role = 'organizer'});
  final String id;
  final String name;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final String? venueName;
  final String? city;
  final int eventCount;
  final int confirmed;
  final int pending;
  final String role;

  factory OrganizedTournament.fromJson(Map<String, dynamic> j) => OrganizedTournament(
        id: j['id'] as String, name: j['name'] as String, status: j['status'] as String,
        startDate: DateTime.parse(j['start_date'] as String), endDate: DateTime.parse(j['end_date'] as String),
        venueName: j['venue_name'] as String?, city: j['city'] as String?, eventCount: _int(j['event_count']),
        confirmed: _int(j['confirmed']), pending: _int(j['pending']), role: (j['role'] as String?) ?? 'organizer');

  @override
  List<Object?> get props => [id, name, status, startDate, endDate, venueName, city, eventCount, confirmed, pending, role];
}

class VenueOption extends Equatable {
  const VenueOption({required this.id, required this.name, required this.city, this.courts});
  final String id;
  final String name;
  final String city;
  final int? courts;

  factory VenueOption.fromJson(Map<String, dynamic> j) =>
      VenueOption(id: j['id'] as String, name: j['name'] as String, city: j['city'] as String, courts: (j['courts'] as num?)?.toInt());

  @override
  List<Object?> get props => [id, name, city, courts];
}

class AdminEntry extends Equatable {
  const AdminEntry({required this.id, required this.status, required this.name, this.seed, this.phones = const []});
  final String id;
  final String status;
  final String name;
  final int? seed;
  final List<String> phones;

  factory AdminEntry.fromJson(Map<String, dynamic> j) => AdminEntry(
      id: j['id'] as String, status: j['status'] as String, name: (j['name'] as String?) ?? '',
      seed: (j['seed'] as num?)?.toInt(), phones: ((j['phones'] as List?) ?? const []).whereType<String>().toList());

  @override
  List<Object?> get props => [id, status, name, seed, phones];
}

class AdminMatch extends Equatable {
  const AdminMatch({required this.id, required this.round, required this.position, required this.status, required this.roundLabel,
      this.court, this.sideA, this.sideB, this.gamesA = 0, this.gamesB = 0, this.winnerSide});
  final String id;
  final int round;
  final int position;
  final String status;
  final String roundLabel;
  final String? court;
  final String? sideA;
  final String? sideB;
  final int gamesA;
  final int gamesB;
  final String? winnerSide;

  bool get playable => status == 'scheduled' || status == 'live';

  factory AdminMatch.fromJson(Map<String, dynamic> j) => AdminMatch(
      id: j['id'] as String, round: _int(j['round']), position: _int(j['position']), status: j['status'] as String,
      roundLabel: (j['round_label'] as String?) ?? 'Round ${j['round']}', court: j['court'] as String?,
      sideA: j['side_a'] as String?, sideB: j['side_b'] as String?, gamesA: _int(j['games_a']), gamesB: _int(j['games_b']),
      winnerSide: j['winner_side'] as String?);

  @override
  List<Object?> get props => [id, round, position, status, court, sideA, sideB, gamesA, gamesB, winnerSide];
}

class AdminEvent extends Equatable {
  const AdminEvent({required this.id, required this.name, required this.category, required this.format, required this.status,
      required this.feePaise, required this.maxEntries, this.scoringLabel, this.entries = const [], this.matches = const []});
  final String id;
  final String name;
  final String category;
  final String format;
  final String status;
  final int feePaise;
  final int maxEntries;
  final String? scoringLabel;
  final List<AdminEntry> entries;
  final List<AdminMatch> matches;

  int get confirmed => entries.where((e) => e.status == 'confirmed').length;
  int get held => entries.where((e) => e.status == 'pending_payment').length;
  int get waitlisted => entries.where((e) => e.status == 'waitlisted').length;
  bool get hasDraw => matches.isNotEmpty;
  bool get playStarted => matches.any((m) => const {'live', 'completed', 'walkover', 'retired'}.contains(m.status));

  factory AdminEvent.fromJson(Map<String, dynamic> j) => AdminEvent(
      id: j['id'] as String, name: j['name'] as String, category: j['category'] as String, format: j['format'] as String,
      status: j['status'] as String, feePaise: _int(j['entry_fee_paise']), maxEntries: _int(j['max_entries']),
      scoringLabel: j['scoring_label'] as String?,
      entries: ((j['entries'] as List?) ?? const []).map((e) => AdminEntry.fromJson(e as Map<String, dynamic>)).toList(),
      matches: ((j['matches'] as List?) ?? const []).map((e) => AdminMatch.fromJson(e as Map<String, dynamic>)).toList());

  @override
  List<Object?> get props => [id, name, category, format, status, feePaise, maxEntries, entries, matches];
}

class StaffMember extends Equatable {
  const StaffMember({required this.userId, required this.name, required this.role});
  final String userId;
  final String name;
  final String role;

  factory StaffMember.fromJson(Map<String, dynamic> j) =>
      StaffMember(userId: j['user_id'] as String, name: (j['name'] as String?) ?? '', role: j['role'] as String);

  @override
  List<Object?> get props => [userId, name, role];
}

class Money extends Equatable {
  const Money({this.collected = 0, this.platformFee = 0, this.gst = 0, this.refunded = 0, this.payable = 0});
  final int collected;
  final int platformFee;
  final int gst;
  final int refunded;
  final int payable;

  factory Money.fromJson(Map<String, dynamic>? j) => j == null
      ? const Money()
      : Money(collected: _int(j['collected']), platformFee: _int(j['platform_fee']), gst: _int(j['platform_fee_gst']),
          refunded: _int(j['refunded']), payable: _int(j['organizer_payable']));

  @override
  List<Object?> get props => [collected, platformFee, gst, refunded, payable];
}

class AdminView extends Equatable {
  const AdminView({required this.id, required this.name, required this.status, required this.startDate, required this.endDate,
      this.deadline, this.venueName, this.venueCity, this.courts, this.kycStatus = 'not_started', this.needsKyc = false,
      this.isOwner = true, this.events = const [], this.staff = const [], this.money = const Money(), this.refundsPending = 0});
  final String id;
  final String name;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? deadline;
  final String? venueName;
  final String? venueCity;
  final int? courts;
  final String kycStatus;
  final bool needsKyc;
  final bool isOwner;
  final List<AdminEvent> events;
  final List<StaffMember> staff;
  final Money money;
  final int refundsPending;

  bool get kycBlocksOpening => needsKyc && kycStatus != 'verified';

  factory AdminView.fromJson(Map<String, dynamic> j) {
    final t = j['tournament'] as Map<String, dynamic>;
    final v = j['venue'] as Map<String, dynamic>?;
    return AdminView(
      id: t['id'] as String, name: t['name'] as String, status: t['status'] as String,
      startDate: DateTime.parse(t['start_date'] as String), endDate: DateTime.parse(t['end_date'] as String),
      deadline: _dt(t['registration_deadline']), isOwner: (t['is_owner'] as bool?) ?? true,
      venueName: v?['name'] as String?, venueCity: v?['city'] as String?, courts: (v?['courts'] as num?)?.toInt(),
      kycStatus: (j['kyc_status'] as String?) ?? 'not_started', needsKyc: (j['needs_kyc'] as bool?) ?? false,
      events: ((j['events'] as List?) ?? const []).map((e) => AdminEvent.fromJson(e as Map<String, dynamic>)).toList(),
      staff: ((j['staff'] as List?) ?? const []).map((e) => StaffMember.fromJson(e as Map<String, dynamic>)).toList(),
      money: Money.fromJson(j['money'] as Map<String, dynamic>?), refundsPending: _int(j['refunds_pending']),
    );
  }

  @override
  List<Object?> get props => [id, name, status, startDate, endDate, deadline, venueName, courts, kycStatus, needsKyc, events, staff, money, refundsPending];
}

class PayoutAccount extends Equatable {
  const PayoutAccount({required this.legalName, required this.kycStatus, this.upiVpa, this.bankLast4, this.ifsc, this.panLast4, this.gstin, this.notes});
  final String legalName;
  final String kycStatus; // pending | verified | rejected
  final String? upiVpa;
  final String? bankLast4;
  final String? ifsc;
  final String? panLast4;
  final String? gstin;
  final String? notes;

  factory PayoutAccount.fromJson(Map<String, dynamic> j) => PayoutAccount(
      legalName: j['legal_name'] as String, kycStatus: j['kyc_status'] as String, upiVpa: j['upi_vpa'] as String?,
      bankLast4: j['bank_account_last4'] as String?, ifsc: j['ifsc'] as String?, panLast4: j['pan_last4'] as String?,
      gstin: j['gstin'] as String?, notes: j['kyc_notes'] as String?);

  @override
  List<Object?> get props => [legalName, kycStatus, upiVpa, bankLast4, ifsc, panLast4, gstin, notes];
}
