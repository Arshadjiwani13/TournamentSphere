import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/auth_repository.dart';
import '../domain/profile.dart';

enum AuthStatus { unknown, signedOut, needsProfile, signedIn }

class AuthState extends Equatable {
  const AuthState(this.status, [this.profile]);
  final AuthStatus status;
  final Profile? profile;

  bool get isSignedIn => status == AuthStatus.signedIn;

  @override
  List<Object?> get props => [status, profile];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState(AuthStatus.unknown)) {
    _sub = _repo.userIdChanges.listen((_) => refresh());
    refresh();
  }

  final AuthRepository _repo;
  late final StreamSubscription<String?> _sub;

  Future<void> refresh() async {
    if (_repo.currentUserId == null) {
      if (!isClosed) emit(const AuthState(AuthStatus.signedOut));
      return;
    }
    try {
      final p = await _repo.myProfile();
      if (!isClosed) emit(AuthState(p.isComplete ? AuthStatus.signedIn : AuthStatus.needsProfile, p));
    } catch (_) {
      if (!isClosed) emit(const AuthState(AuthStatus.signedOut));
    }
  }

  Future<void> saveProfile({required String fullName, required Gender gender, required DateTime dateOfBirth}) async {
    await _repo.updateProfile(fullName: fullName, gender: gender, dateOfBirth: dateOfBirth);
    await refresh();
  }

  Future<void> signOut() async {
    await _repo.signOut();
    await refresh();
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
