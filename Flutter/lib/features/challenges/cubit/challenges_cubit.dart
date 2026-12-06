import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/challenges_repository.dart';

class ChallengesState {
  const ChallengesState({this.loading = true, this.offline = false, this.today, this.history = const []});

  final bool loading;
  final bool offline;
  final Challenge? today;
  final List<ChallengeDay> history;

  int get doneCount => history.where((d) => d.challenge.done).length;
}

class ChallengesCubit extends Cubit<ChallengesState> {
  ChallengesCubit(this._repo) : super(const ChallengesState());

  final ChallengesRepository _repo;

  Future<void> load() async {
    try {
      final today = await _repo.today();
      final history = await _repo.history();
      emit(ChallengesState(loading: false, today: today, history: history));
    } catch (_) {
      emit(const ChallengesState(loading: false, offline: true));
    }
  }

  Future<void> setDone(bool done) async {
    await _repo.setDone(done);
    await load();
  }
}
