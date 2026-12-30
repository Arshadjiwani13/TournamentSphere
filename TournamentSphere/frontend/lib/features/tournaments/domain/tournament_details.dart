import 'package:equatable/equatable.dart';

DateTime? _dt(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();
int _int(Object? v) => (v as num?)?.toInt() ?? 0;

class VenueInfo extends Equatable {
  const VenueInfo({required this.name, required this.city, this.address, this.courts, this.lat, this.lng});
  final String name;
  final String city;
  final String? address;
  final int? courts;
  final double? lat;
  final double? lng;

  factory VenueInfo.fromJson(Map<String, dynamic> j) => VenueInfo(
        name: j['name'] as String,
        city: j['city'] as String,
        address: j['address'] as String?,
        courts: (j['courts'] as num?)?.toInt(),
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
      );

  @override
  List<Object?> get props => [name, city, address, courts, lat, lng];
}

class EventInfo extends Equatable {
  const EventInfo({
    required this.id, required this.name, required this.category, required this.categoryLabel,
    required this.format, required this.feePaise, required this.maxEntries, required this.players,
    required this.genderRule, required this.status, this.scoringLabel, this.minAge, this.maxAge,
    this.confirmed = 0, this.held = 0, this.waitlisted = 0, this.spotsLeft = 0,
  });

  final String id;
  final String name;
  final String category;
  final String categoryLabel;
  final String format;
  final String? scoringLabel;
  final int feePaise;
  final int maxEntries;
  final int players;
  final String genderRule; // male | female | mixed | any
  final String status;
  final int? minAge;
  final int? maxAge;
  final int confirmed;
  final int held;
  final int waitlisted;
  final int spotsLeft;

  bool get isDoubles => players == 2;
  bool get isFull => spotsLeft <= 0;
  bool get isOpen => status == 'open';

  String get formatLabel => format == 'round_robin' ? 'Round robin' : 'Knockout';

  String? get ageLabel => switch ((minAge, maxAge)) {
        (null, null) => null,
        (null, final int max) => 'Under ${max + 1}',
        (final int min, null) => '$min and over',
        (final int min, final int max) => 'Ages $min–$max',
      };

  factory EventInfo.fromJson(Map<String, dynamic> j) => EventInfo(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        categoryLabel: (j['category_label'] as String?) ?? j['category'] as String,
        format: j['format'] as String,
        scoringLabel: j['scoring_label'] as String?,
        feePaise: _int(j['entry_fee_paise']),
        maxEntries: _int(j['max_entries']),
        players: _int(j['players']) == 0 ? 1 : _int(j['players']),
        genderRule: (j['gender_rule'] as String?) ?? 'any',
        status: j['status'] as String,
        minAge: (j['min_age'] as num?)?.toInt(),
        maxAge: (j['max_age'] as num?)?.toInt(),
        confirmed: _int(j['confirmed']),
        held: _int(j['held']),
        waitlisted: _int(j['waitlisted']),
        spotsLeft: _int(j['spots_left']),
      );

  @override
  List<Object?> get props => [id, name, category, format, feePaise, maxEntries, status, confirmed, held, waitlisted, spotsLeft];
}

class MyEntryRef extends Equatable {
  const MyEntryRef({required this.id, required this.eventId, required this.status, this.paymentDueAt, this.canPay = false, this.partnerName});
  final String id;
  final String eventId;
  final String status;
  final DateTime? paymentDueAt;
  final bool canPay;
  final String? partnerName;

  factory MyEntryRef.fromJson(Map<String, dynamic> j) => MyEntryRef(
        id: j['id'] as String,
        eventId: j['event_id'] as String,
        status: j['status'] as String,
        paymentDueAt: _dt(j['payment_due_at']),
        canPay: (j['can_pay'] as bool?) ?? false,
        partnerName: j['partner_name'] as String?,
      );

  @override
  List<Object?> get props => [id, eventId, status, paymentDueAt, canPay, partnerName];
}

class TournamentDetails extends Equatable {
  const TournamentDetails({
    required this.id, required this.name, required this.status, required this.startDate, required this.endDate,
    this.description, this.registrationDeadline, this.organizerName, this.venue,
    this.events = const [], this.myEntries = const [],
  });

  final String id;
  final String name;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final String? description;
  final DateTime? registrationDeadline;
  final String? organizerName;
  final VenueInfo? venue;
  final List<EventInfo> events;
  final List<MyEntryRef> myEntries;

  bool get registrationOpen => status == 'registration_open';

  MyEntryRef? entryFor(String eventId) {
    for (final e in myEntries) {
      if (e.eventId == eventId) return e;
    }
    return null;
  }

  factory TournamentDetails.fromJson(Map<String, dynamic> j) {
    final t = j['tournament'] as Map<String, dynamic>;
    return TournamentDetails(
      id: t['id'] as String,
      name: t['name'] as String,
      status: t['status'] as String,
      startDate: DateTime.parse(t['start_date'] as String),
      endDate: DateTime.parse(t['end_date'] as String),
      description: t['description'] as String?,
      registrationDeadline: _dt(t['registration_deadline']),
      organizerName: t['organizer_name'] as String?,
      venue: j['venue'] == null ? null : VenueInfo.fromJson(j['venue'] as Map<String, dynamic>),
      events: ((j['events'] as List?) ?? const []).map((e) => EventInfo.fromJson(e as Map<String, dynamic>)).toList(),
      myEntries: ((j['my_entries'] as List?) ?? const []).map((e) => MyEntryRef.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  @override
  List<Object?> get props => [id, name, status, startDate, endDate, description, registrationDeadline, organizerName, venue, events, myEntries];
}
