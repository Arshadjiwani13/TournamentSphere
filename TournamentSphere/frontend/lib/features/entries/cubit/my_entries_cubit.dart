import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../../registration/data/registration_repository.dart';
import '../../registration/domain/registration.dart';

class MyEntriesState extends Equatable {
  const MyEntriesState({this.entries = const [], this.loading = true, this.error});
  final List<MyEntry> entries;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [entries, loading, error];
}

class MyEntriesCubit extends Cubit<MyEntriesState> {
  MyEntriesCubit(this._repo) : super(const MyEntriesState());
  final RegistrationRepository _repo;

  Future<void> load() async {
    emit(MyEntriesState(entries: state.entries, loading: true));
    try {
      final list = await _repo.myEntries();
      if (!isClosed) emit(MyEntriesState(entries: list, loading: false));
    } catch (e) {
      if (!isClosed) emit(MyEntriesState(entries: state.entries, loading: false, error: friendlyError(e)));
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> withdraw(String entryId) async {
    try {
      await _repo.withdraw(entryId);
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
