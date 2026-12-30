import 'package:equatable/equatable.dart';

DateTime? _dt(Object? v) => v == null ? null : DateTime.parse(v as String).toLocal();

class EntryResult extends Equatable {
  const EntryResult({required this.id, required this.status, this.paymentDueAt});
  final String id;
  final String status; // pending_payment | confirmed | waitlisted
  final DateTime? paymentDueAt;

  factory EntryResult.fromJson(Map<String, dynamic> j) =>
      EntryResult(id: j['id'] as String, status: j['status'] as String, paymentDueAt: _dt(j['payment_due_at']));

  @override
  List<Object?> get props => [id, status, paymentDueAt];
}

class PartnerCandidate extends Equatable {
  const PartnerCandidate({required this.id, required this.fullName, this.gender});
  final String id;
  final String fullName;
  final String? gender;

  factory PartnerCandidate.fromJson(Map<String, dynamic> j) =>
      PartnerCandidate(id: j['id'] as String, fullName: (j['full_name'] as String?) ?? '', gender: j['gender'] as String?);

  @override
  List<Object?> get props => [id, fullName, gender];
}

class MyEntry extends Equatable {
  const MyEntry({
    required this.entryId, required this.status, required this.eventName, required this.feePaise,
    required this.tournamentId, required this.tournamentName, required this.tournamentStatus,
    required this.startDate, required this.endDate, this.paymentDueAt, this.canPay = false,
    this.venueName, this.city, this.partnerName, this.paymentStatus,
  });

  final String entryId;
  final String status;
  final DateTime? paymentDueAt;
  final bool canPay;
  final String eventName;
  final int feePaise;
  final String tournamentId;
  final String tournamentName;
  final String tournamentStatus;
  final DateTime startDate;
  final DateTime endDate;
  final String? venueName;
  final String? city;
  final String? partnerName;
  final String? paymentStatus;

  bool get awaitingPayment => status == 'pending_payment';
  bool get canWithdraw =>
      tournamentStatus == 'registration_open' && const {'pending_payment', 'confirmed', 'waitlisted'}.contains(status);

  factory MyEntry.fromJson(Map<String, dynamic> j) => MyEntry(
        entryId: j['entry_id'] as String,
        status: j['status'] as String,
        paymentDueAt: _dt(j['payment_due_at']),
        canPay: (j['can_pay'] as bool?) ?? false,
        eventName: j['event_name'] as String,
        feePaise: (j['entry_fee_paise'] as num?)?.toInt() ?? 0,
        tournamentId: j['tournament_id'] as String,
        tournamentName: j['tournament_name'] as String,
        tournamentStatus: j['tournament_status'] as String,
        startDate: DateTime.parse(j['start_date'] as String),
        endDate: DateTime.parse(j['end_date'] as String),
        venueName: j['venue_name'] as String?,
        city: j['city'] as String?,
        partnerName: j['partner_name'] as String?,
        paymentStatus: j['payment_status'] as String?,
      );

  @override
  List<Object?> get props => [entryId, status, paymentDueAt, canPay, eventName, tournamentStatus, paymentStatus, partnerName];
}
