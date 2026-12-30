import 'package:equatable/equatable.dart';

enum Gender { male, female, other }

class Profile extends Equatable {
  const Profile({required this.id, this.fullName = '', this.phone, this.gender, this.dateOfBirth, this.roles = const []});

  final String id;
  final String fullName;
  final String? phone;
  final Gender? gender;
  final DateTime? dateOfBirth;
  final List<String> roles;

  /// Name, gender and date of birth are needed for event eligibility checks.
  bool get isComplete => fullName.trim().length >= 2 && gender != null && dateOfBirth != null;

  /// "+91 99990 00002" from "919999000002".
  String get displayPhone {
    final p = phone;
    if (p == null || p.length != 12 || !p.startsWith('91')) return p == null ? '' : '+$p';
    return '+91 ${p.substring(2, 7)} ${p.substring(7)}';
  }

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'] as String,
        fullName: (j['full_name'] as String?) ?? '',
        phone: j['phone'] as String?,
        gender: switch (j['gender']) { 'male' => Gender.male, 'female' => Gender.female, 'other' => Gender.other, _ => null },
        dateOfBirth: j['date_of_birth'] == null ? null : DateTime.parse(j['date_of_birth'] as String),
        roles: ((j['roles'] as List?) ?? const []).cast<String>(),
      );

  @override
  List<Object?> get props => [id, fullName, phone, gender, dateOfBirth, roles];
}
