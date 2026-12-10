import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_viewmodel.dart';
import 'plans_viewmodel.dart';

/// The date the user has selected on the Voting screen (before submitting).
/// Starts from the vote they already cast, if any. Family arg: plan id.
final selectedDateProvider = NotifierProvider.autoDispose
    .family<SelectedDateViewModel, int?, String>(SelectedDateViewModel.new);

class SelectedDateViewModel extends Notifier<int?> {
  SelectedDateViewModel(this.planId);
  final String planId;

  @override
  int? build() {
    final uid = ref.read(currentUserProvider)?.uid;
    final plan = ref.read(planByIdProvider(planId)).value;
    return plan?.dateVotes[uid];
  }

  void select(int index) => state = index;
}
