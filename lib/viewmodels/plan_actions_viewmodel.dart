import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../data/models/app_user.dart';
import '../data/models/plan.dart';
import '../data/repositories/plan_repository.dart';
import 'auth_viewmodel.dart';
import 'providers.dart';

/// Result of an action: either a value or a friendly error message.
class ActionResult<T> {
  const ActionResult.ok(this.value) : error = null;
  const ActionResult.fail(this.error) : value = null;
  final T? value;
  final String? error;
  bool get isOk => error == null;
}

/// Actions on a plan (join, leave, vote, delete...). State = busy flag.
final planActionsProvider = NotifierProvider<PlanActionsViewModel, bool>(
  PlanActionsViewModel.new,
);

class PlanActionsViewModel extends Notifier<bool> {
  @override
  bool build() => false;

  PlanRepository get _repo => ref.read(planRepositoryProvider);

  Future<ActionResult<T>> _run<T>(
    Future<T> Function(PlanRepository repo) action,
  ) async {
    state = true;
    try {
      final value = await action(_repo);
      return ActionResult.ok(value);
    } catch (e) {
      return ActionResult.fail(friendlyError(e));
    } finally {
      if (ref.mounted) state = false;
    }
  }

  AppUser get _user {
    final user = ref.read(currentUserProvider);
    if (user == null) throw const AppException('Please sign in again.');
    return user;
  }

  Future<ActionResult<Plan>> joinByCode(String code) =>
      _run((r) => r.joinByCode(code, _user));

  Future<ActionResult<Plan>> findByCode(String code) =>
      _run((r) => r.findByCode(code));

  Future<ActionResult<Plan>> join(Plan plan) =>
      _run((r) => r.join(plan, _user));

  Future<ActionResult<void>> leave(Plan plan) =>
      _run((r) => r.leave(plan, _user));

  Future<ActionResult<void>> removeMember(Plan plan, Participant p) =>
      _run((r) => r.removeMember(plan, p));

  Future<ActionResult<void>> addPendingInvite(Plan plan, String email) =>
      _run((r) => r.addPendingInvite(plan, email));

  Future<ActionResult<void>> removePendingInvite(Plan plan, String email) =>
      _run((r) => r.removePendingInvite(plan, email));

  Future<ActionResult<void>> delete(Plan plan) =>
      _run((r) => r.deletePlan(plan));

  Future<ActionResult<Plan>> cancel(Plan plan) => _run(
    (r) => r.updateStatus(
      plan,
      PlanStatus.cancelled,
      '${plan.title} was cancelled',
    ),
  );

  Future<ActionResult<Plan>> complete(Plan plan) => _run(
    (r) => r.updateStatus(
      plan,
      PlanStatus.completed,
      '${plan.title} is completed',
    ),
  );

  Future<ActionResult<Plan>> reopen(Plan plan) => _run(
    (r) => r.updateStatus(
      plan,
      plan.votingClosed ? PlanStatus.confirmed : PlanStatus.voting,
      '${plan.title} is back on',
    ),
  );

  Future<ActionResult<void>> voteForDate(Plan plan, int index) =>
      _run((r) => r.voteForDate(plan, _user, index));

  Future<ActionResult<void>> toggleIdea(Plan plan, ActivityIdea idea) =>
      _run((r) => r.toggleIdeaVote(plan, _user, idea));

  Future<ActionResult<void>> addIdea(Plan plan, String title) =>
      _run((r) => r.addIdea(plan, _user, title));

  Future<ActionResult<void>> confirmDate(Plan plan, int index) =>
      _run((r) => r.confirmDate(plan, index));
}
