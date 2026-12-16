import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/validators.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/plan_form_viewmodel.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/category_selector.dart';
import '../../widgets/common.dart';
import '../../widgets/cover_picker.dart';
import '../../widgets/gradient_button.dart';

/// Create a new plan (Create tab, [planId] == null) or edit an existing one.
class PlanFormScreen extends ConsumerStatefulWidget {
  const PlanFormScreen({super.key, required this.planId});

  final String? planId;

  @override
  ConsumerState<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends ConsumerState<PlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _budget = TextEditingController();
  final _groupSize = TextEditingController(text: '6');
  final _scroll = ScrollController();

  String get _arg => widget.planId ?? '';

  @override
  void initState() {
    super.initState();
    final plan = ref.read(planFormViewModelProvider(_arg)).original;
    if (plan != null) {
      _title.text = plan.title;
      _description.text = plan.description;
      _location.text = plan.location;
      _budget.text = plan.budget == 0 ? '' : plan.budget.toStringAsFixed(0);
      _groupSize.text = plan.maxParticipants.toString();
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _location, _budget, _groupSize]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  PlanFormViewModel get _vm =>
      ref.read(planFormViewModelProvider(_arg).notifier);

  Future<DateTime?> _pickDay({DateTime? initial}) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final last = now.add(const Duration(days: 365));
    var start = initial ?? now.add(const Duration(days: 1));
    // Keep the initial date inside the allowed range (e.g. editing a past plan).
    if (start.isBefore(first)) start = first;
    if (start.isAfter(last)) start = last;
    return showDatePicker(
      context: context,
      initialDate: start,
      firstDate: first,
      lastDate: last,
    );
  }

  Future<void> _pickDeadline() async {
    final state = ref.read(planFormViewModelProvider(_arg));
    final day = await _pickDay(initial: state.deadline ?? DateTime.now());
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: state.deadline != null
          ? TimeOfDay.fromDateTime(state.deadline!)
          : const TimeOfDay(hour: 20, minute: 0),
    );
    if (time == null) return;
    _vm.setDeadline(
      DateTime(day.year, day.month, day.day, time.hour, time.minute),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final fieldsOk = _formKey.currentState!.validate();
    final datesOk = _vm.checkDates();
    if (!fieldsOk || !datesOk) {
      showAppSnack(context, 'Please fix the highlighted fields', error: true);
      return;
    }
    final result = await _vm.save(
      title: _title.text,
      description: _description.text,
      location: _location.text,
      budget: double.tryParse(_budget.text.trim()) ?? 0,
      groupSize: int.parse(_groupSize.text.trim()),
    );
    if (!mounted) return;
    if (!result.isOk) {
      showAppSnack(context, result.error!, error: true);
      return;
    }
    final plan = result.value!;
    final offlineNote = plan.syncPending
        ? ' Saved offline: it will sync when you are back online.'
        : '';
    if (widget.planId == null) {
      showAppSnack(context, 'Plan created!$offlineNote');
      _formKey.currentState!.reset();
      for (final c in [_title, _description, _location, _budget]) {
        c.clear();
      }
      _groupSize.text = '6';
      _vm.reset();
      if (_scroll.hasClients) _scroll.jumpTo(0);
      context.push(Routes.invite(plan.id));
    } else {
      showAppSnack(context, 'Changes saved.$offlineNote');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(planFormViewModelProvider(_arg));
    final user = ref.watch(currentUserProvider);
    final isEdit = widget.planId != null;

    if (isEdit && state.original == null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const ScreenHeader(title: 'Edit plan'),
                const Spacer(),
                const Text(
                  'This plan could not be loaded.',
                  style: AppText.body,
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      );
    }

    final body = SafeArea(
      bottom: false,
      child: Form(
        key: _formKey,
        // A Column (not a lazy ListView) so every field is built and validated.
        child: SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.fromLTRB(20, 17, 20, isEdit ? 40 : kNavClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenHeader(
                title: isEdit ? 'Edit plan' : 'Create a plan',
                subtitle: isEdit
                    ? 'Update the details'
                    : "Let's get everyone together",
              ),
              if (!isEdit) const _Stepper(step: 0),
              Text(
                isEdit ? 'MAKE IT BETTER' : 'START SOMETHING FUN',
                style: AppText.eyebrow,
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  text: "What's the\n",
                  children: [
                    TextSpan(
                      text: 'plan, ${Fmt.firstName(user?.name ?? '')}?',
                      style: const TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
                style: AppText.h1,
              ),
              const SizedBox(height: 7),
              const Text(
                'Add a few details to get your crew excited.',
                style: AppText.body,
              ),
              AppTextField(
                label: 'Plan name',
                hint: 'e.g. Friday night hangout',
                icon: LucideIcons.sparkles,
                controller: _title,
                validator: Validators.planTitle,
                maxLength: 50,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 14),
              const FieldLabel('Choose a category'),
              CategorySelector(
                selected: state.category,
                onChanged: _vm.setCategory,
              ),
              const SizedBox(height: 14),
              const FieldLabel('Choose a cover'),
              CoverPicker(
                category: state.category,
                selected: state.coverImage,
                onChanged: _vm.setCover,
              ),
              AppTextField(
                label: 'Description',
                hint: 'Tell your friends about it...',
                icon: LucideIcons.messageCircle,
                controller: _description,
                validator: Validators.description,
                maxLines: 3,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
              ),
              Row(
                children: [
                  Expanded(
                    child: AppPickerField(
                      label: 'Date',
                      hint: 'Choose date',
                      icon: LucideIcons.calendarDays,
                      enabled: !state.datesLocked,
                      hasError: state.dateError != null && state.date == null,
                      value: state.date == null
                          ? null
                          : Fmt.dateWithYear(state.date!),
                      onTap: () async {
                        final d = await _pickDay(initial: state.date);
                        if (d != null) _vm.setDate(d);
                      },
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: AppPickerField(
                      label: 'Time',
                      hint: 'Choose time',
                      icon: LucideIcons.clock,
                      enabled: !state.datesLocked,
                      hasError: state.dateError != null && state.time == null,
                      value: state.time == null
                          ? null
                          : Fmt.time(
                              DateTime(
                                2000,
                                1,
                                1,
                                state.time!.hour,
                                state.time!.minute,
                              ),
                            ),
                      onTap: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime:
                              state.time ??
                              const TimeOfDay(hour: 19, minute: 0),
                        );
                        if (t != null) _vm.setTime(t);
                      },
                    ),
                  ),
                ],
              ),
              _CandidateDates(
                state: state,
                onAdd: () async {
                  final d = await _pickDay(
                    initial: state.date?.add(const Duration(days: 1)),
                  );
                  if (d != null) _vm.addAltDate(d);
                },
                onRemove: _vm.removeAltDate,
              ),
              AppPickerField(
                label: 'Voting deadline',
                hint: 'When should voting close?',
                icon: LucideIcons.hourglass,
                enabled: !state.datesLocked,
                hasError: state.dateError != null && state.deadline == null,
                value: state.deadline == null
                    ? null
                    : '${Fmt.dateWithYear(state.deadline!)} · ${Fmt.time(state.deadline!)}',
                onTap: _pickDeadline,
              ),
              if (state.dateError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    state.dateError!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 11,
                    ),
                  ),
                ),
              AppTextField(
                label: 'Location',
                hint: 'Add a location',
                icon: LucideIcons.mapPin,
                controller: _location,
                validator: Validators.location,
                textCapitalization: TextCapitalization.words,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: 'Budget per person',
                      hint: 'Optional (Rs)',
                      icon: LucideIcons.wallet,
                      controller: _budget,
                      validator: Validators.budget,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      label: 'Group size',
                      hint: 'Max',
                      icon: LucideIcons.users,
                      controller: _groupSize,
                      validator: Validators.groupSize,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.compass,
                      size: 18,
                      color: AppColors.lavender,
                    ),
                    const SizedBox(width: 11),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Show on Explore', style: AppText.title),
                          Text(
                            'Anyone can find and join while spots are open',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: state.isPublic,
                      onChanged: _vm.setPublic,
                      activeTrackColor: AppColors.accent,
                      activeThumbColor: Colors.white,
                      inactiveTrackColor: AppColors.surface2,
                      inactiveThumbColor: AppColors.muted,
                      trackOutlineColor: const WidgetStatePropertyAll(
                        AppColors.borderStrong,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              GradientButton(
                label: isEdit ? 'Save changes' : 'Continue to Invite Friends',
                icon: isEdit ? LucideIcons.check : LucideIcons.chevronRight,
                loading: state.saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );

    return isEdit ? Scaffold(body: body) : body;
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? AppColors.accent : const Color(0xFF333333),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// The main date plus up to two alternative dates friends can vote on.
class _CandidateDates extends StatelessWidget {
  const _CandidateDates({
    required this.state,
    required this.onAdd,
    required this.onRemove,
  });

  final PlanFormState state;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final locked = state.datesLocked;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Dates to vote on (2–3)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (locked)
                // Locked: show the real voting options, highlighting the winner.
                for (final d in state.original!.candidateDates)
                  _DateChip(
                    label: Fmt.shortDate(d),
                    main: state.original!.votingClosed
                        ? d == state.original!.dateTime
                        : d == state.original!.candidateDates.first,
                  )
              else ...[
                _DateChip(
                  label: state.date == null
                      ? 'Main date'
                      : Fmt.shortDate(state.date!),
                  main: true,
                ),
                for (var i = 0; i < state.altDates.length; i++)
                  _DateChip(
                    label: Fmt.shortDate(state.altDates[i]),
                    onRemove: () => onRemove(i),
                  ),
              ],
              if (!locked && state.altDates.length < 2)
                ActionChip(
                  avatar: const Icon(
                    LucideIcons.plus,
                    size: 14,
                    color: AppColors.accentSoft,
                  ),
                  label: const Text('Add date'),
                  labelStyle: const TextStyle(
                    fontSize: 11,
                    color: AppColors.accentSoft,
                  ),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.navBorder),
                  shape: const StadiumBorder(),
                  onPressed: onAdd,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            locked
                ? 'Dates are locked because friends have started voting.'
                : 'Your main date is option 1. Add alternatives so your crew can vote.',
            style: AppText.small,
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, this.main = false, this.onRemove});
  final String label;
  final bool main;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(12, 7, onRemove == null ? 12 : 6, 7),
    decoration: BoxDecoration(
      color: main ? AppColors.selectedBg : AppColors.surface2,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: main ? AppColors.accent : AppColors.borderStrong,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          LucideIcons.calendarDays,
          size: 13,
          color: main ? AppColors.lavender : AppColors.label,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        if (onRemove != null) ...[
          const SizedBox(width: 2),
          InkWell(
            onTap: onRemove,
            customBorder: const CircleBorder(),
            child: const Padding(
              padding: EdgeInsets.all(3),
              child: Icon(LucideIcons.x, size: 13, color: AppColors.muted),
            ),
          ),
        ],
      ],
    ),
  );
}
