import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/profile.dart';

abstract class AuthRepository {
  String? get currentUserId;

  /// Emits the signed-in user id (or null) whenever the session changes.
  Stream<String?> get userIdChanges;

  /// [phone] in E.164 form, e.g. +919999000002.
  Future<void> sendOtp(String phone);
  Future<void> verifyOtp(String phone, String code);
  Future<void> signOut();
  Future<Profile> myProfile();
  Future<void> updateProfile({required String fullName, required Gender gender, required DateTime dateOfBirth});
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Stream<String?> get userIdChanges => _client.auth.onAuthStateChange.map((s) => s.session?.user.id);

  @override
  Future<void> sendOtp(String phone) => _client.auth.signInWithOtp(phone: phone);

  @override
  Future<void> verifyOtp(String phone, String code) =>
      _client.auth.verifyOTP(phone: phone, token: code, type: OtpType.sms);

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<Profile> myProfile() async =>
      Profile.fromJson(await _client.rpc('get_my_profile') as Map<String, dynamic>);

  @override
  Future<void> updateProfile({required String fullName, required Gender gender, required DateTime dateOfBirth}) =>
      _client.from('profiles').update({
        'full_name': fullName.trim(),
        'gender': gender.name,
        'date_of_birth': dateOfBirth.toIso8601String().substring(0, 10),
      }).eq('id', currentUserId!);
}
