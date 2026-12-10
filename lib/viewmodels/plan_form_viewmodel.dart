import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../data/models/plan.dart';
import '../data/models/plan_category.dart';
import '../data/models/plan_covers.dart';
import 'auth_viewmodel.dart';
import 'plan_actions_viewmodel.dart';
import 'plans_viewmodel.dart';
import 'providers.dart';

/// Non-text values of the Create / Edit Plan form.
class PlanFormState {
  const PlanFormState({
    this.original,
    this.category = PlanCategory.movies,
    this.coverImage = 'movies_1',
    this.date,
    this.time,
    this.altDates = const [],
    this.deadline,
    this.isPublic = false,
    this.saving = false,
    this.dateError,
  });

  final Plan? original;
  final PlanCategory category;
  final String coverImage;
  final DateTime? date;
  final TimeOfDay? time;
  final List<DateTime> altDates;
  final DateTime? deadline;
  final bool isPublic;
  final bool saving;
  final String? dateError;

  bool get isEdit => original != null;

  /// Dates cannot change once friends have started voting.
  bool get datesLocked =>
      original != null &&
      (original!.dateVotes.isNotEmpty || original!.votingClosed);

  PlanFormState copyWith({
    PlanCategory? category,
    String? coverImage,
    DateTime? date,
    TimeOfDay? time,
    List<DateTime>? altDates,
    DateTime? deadline,
    bool? isPublic,
    bool? saving,
    String? dateError,
    bool clearError = false,
  }) => PlanFormState(
    original: original,
    category: category ?? this.category,
    coverImage: coverImage ?? this.coverImage,
    date: date ?? this.date,
    time: time ?? this.time,
    altDates: altDates ?? this.altDates,
    deadline: deadline ?? this.deadline,
    isPublic: isPublic ?? this.isPublic,
    saving: saving ?? this.saving,
    dateError: clearError ? null : (dateError ?? this.dateError),
  );
}

/// Family argument: the plan id when editing, or '' for a new plan.
final planFormViewModelProvider = NotifierProvider.autoDispose
    .family<PlanFormViewModel, PlanFormState, String>(PlanFormViewModel.new);

class PlanFormViewModel extends Notifier<PlanFormState> {
  PlanFormViewModel(this.planId);
  final String planId;

  @override
  PlanFormState build() {
    if (planId.isEmpty) return const PlanFormState();
    final plan = ref
        .read(myPlansProvider)
        .value
        ?.where((p) => p.id == planId)
        .firstOrNull;
    if (plan == null) return const PlanFormState();
    final dates = plan.candidateDates.isEmpty
        ? [plan.dateTime]
        : plan.candidateDates;
    return PlanFormState(
      original: plan,
      category: plan.category,
      coverImage: plan.coverImage,
      // A confirmed plan shows its final date; otherwise the host's pick.
      date: _day(plan.votingClosed ? plan.dateTime : dates.first),
      time: TimeOfDay.fromDateTime(
        plan.votingClosed ? plan.dateTime : dates.first,
      ),
      altDates: dates.skip(1).map(_day).toList(),
      deadline: plan.votingDeadline,
      isPublic: plan.isPublic,
    );
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  void reset() => state = const PlanFormState();

  /// Changing category picks that category's first cover by default.
  void setCategory(PlanCategory c) {
    if (c == state.category) return;
    state = state.copyWith(category: c, coverImage: PlanCovers.defaultKey(c));
  }

  void setCover(String key) {
    if (PlanCovers.keysFor(state.category).contains(key)) {
      state = state.copyWith(coverImage: key);
    }
  }

  void setPublic(bool v) => state = state.copyWith(isPublic: v);
  void setDate(DateTime d) =>
      state = state.copyWith(date: _day(d), clearError: true);
  void setTime(TimeOfDay t) =>
      state = state.copyWith(time: t, clearError: true);
  void setDeadline(DateTime d) =>
      state = state.copyWith(deadline: d, clearError: true);

  void addAltDate(DateTime d) {
    if (state.altDates.length >= 2) return;
    state = state.copyWith(
      altDates: [...state.altDates, _day(d)],
      clearError: true,
    );
  }

  void removeAltDate(int index) {
    final list = [...state.altDates]..removeAt(index);
    state = state.copyWith(altDates: list);
  }

  DateTime _withTime(DateTime day) {
    final t = state.time ?? const TimeOfDay(hour: 19, minute: 0);
    return DateTime(day.year, day.month, day.day, t.hour, t.minute);
  }

  /// Shows the date error (if any) without saving. Returns true when valid.
  bool checkDates() {
    final error = _validateDates(DateTime.now());
    state = state.copyWith(dateError: error, clearError: error == null);
    return error == null;
  }

  /// Checks the date, time and voting fields. Returns an error or null.
  String? _validateDates(DateTime now) {
    if (state.date == null) return 'Choose a date for your plan';
    if (state.time == null) return 'Choose a time for your plan';
    if (state.datesLocked) return null;
    final all = [state.date!, ...state.altDates];
    if (all.length < 2) {
      return 'Add at least one alternative date so friends can vote';
    }
    if (all.map((d) => d.millisecondsSinceEpoch).toSet().length != all.length) {
      return 'Candidate dates must be different days';
    }
    final first = all.map(_withTime).reduce((a, b) => a.isBefore(b) ? a : b);
    if (!first.isAfter(now)) return 'Candidate dates must be in the future';
    if (state.deadline == null) return 'Set a voting deadline';
    if (!state.deadline!.isAfter(now)) {
      return 'The voting deadline must be in the future';
    }
    if (state.deadline!.isAfter(first)) {
      return 'Voting must close before the earliest candidate date';
    }
    return null;
  }

  Future<ActionResult<Plan>> save({
    required String title,
    required String description,
    required String location,
    required double budget,
    required int groupSize,
  }) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return const ActionResult.fail('Please sign in again.');
    final now = DateTime.now();
    final dateError = _validateDates(now);
    if (dateError != null) {
      state = state.copyWith(dateError: dateError);
      return ActionResult.fail(dateError);
    }
    final original = state.original;
    if (original != null && groupSize < original.memberCount) {
      return ActionResult.fail(
        'Group size cannot be less than the ${original.memberCount} people already in',
      );
    }

    final candidates = state.datesLocked
        ? original!.candidateDates
        : ([state.date!, ...state.altDates].map(_withTime).toList()..sort());
    final repo = ref.read(planRepositoryProvider);
    state = state.copyWith(saving: true, clearError: true);
    try {
      final Plan plan;
      if (original == null) {
        plan = Plan(
          id: repo.newId(),
          title: title.trim(),
          category: state.category,
          coverImage: state.coverImage,
          description: description.trim(),
          dateTime: _withTime(state.date!),
          location: location.trim(),
          budget: budget,
          maxParticipants: groupSize,
          candidateDates: candidates,
          votingDeadline: state.deadline,
          votingClosed: false,
          status: PlanStatus.voting,
          hostId: user.uid,
          hostName: user.name,
          inviteCode: repo.generateCode(),
          isPublic: state.isPublic,
          members: {
            user.uid: Participant(
              uid: user.uid,
              name: user.name,
              joinedAt: now,
            ),
          },
          pendingInvites: const [],
          dateVotes: const {},
          ideas: const {},
          lastActivity: '${user.name} created ${title.trim()}',
          lastActivityAt: now,
          createdAt: now,
          updatedAt: now,
        );
      } else {
        plan = original.copyWith(
          title: title.trim(),
          category: state.category,
          coverImage: state.coverImage,
          description: description.trim(),
          dateTime: original.votingClosed ? null : _withTime(state.date!),
          location: location.trim(),
          budget: budget,
          maxParticipants: groupSize,
          candidateDates: candidates,
          votingDeadline: state.deadline,
          isPublic: state.isPublic,
          lastActivity: '${user.name} updated ${title.trim()}',
          lastActivityAt: now,
          updatedAt: now,
        );
      }
      final saved = await repo.savePlan(plan, isNew: original == null);
      return ActionResult.ok(saved);
    } catch (e) {
      return ActionResult.fail(friendlyError(e));
    } finally {
      if (ref.mounted) state = state.copyWith(saving: false);
    }
  }
}
