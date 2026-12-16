import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/plan.dart';
import '../../widgets/status_chip.dart';

/// "Voting has officially closed!" box shown on the Plan Details page.
///
/// It appears by itself as soon as voting is over, either because the
/// deadline passed or because the organiser confirmed a date.
class VotingResultBox extends StatelessWidget {
  const VotingResultBox({super.key, required this.plan, required this.now});

  final Plan plan;
  final DateTime now;

  /// True when this plan had a vote and that vote is now finished.
  static bool shouldShow(Plan plan, DateTime now) {
    if (plan.candidateDates.isEmpty) return false; // nothing was voted on
    if (plan.status == PlanStatus.cancelled) return false;
    return !plan.isVotingOpen(now);
  }

  /// When voting closed: the time the organiser closed it, otherwise the
  /// deadline (if it has passed), otherwise the last time the plan changed.
  DateTime get _closedAt {
    if (plan.votingClosedAt != null) return plan.votingClosedAt!;
    final deadline = plan.votingDeadline;
    if (deadline != null && !now.isBefore(deadline)) return deadline;
    return plan.updatedAt;
  }

  /// The final outing date, based on the real votes.
  /// * Organiser confirmed a date -> that date (saved in plan.dateTime).
  /// * Deadline passed -> the date with the most votes.
  /// * Nobody voted -> the originally proposed date.
  DateTime get _finalDate {
    final hostConfirmed =
        plan.status == PlanStatus.confirmed ||
        plan.status == PlanStatus.completed;
    if (hostConfirmed) return plan.dateTime;
    final leading = plan.leadingDateIndex;
    if (leading != null) return plan.candidateDates[leading];
    return plan.dateTime;
  }

  String _dateAndTime(DateTime d) => '${Fmt.longDate(d)} at ${Fmt.time(d)}';

  @override
  Widget build(BuildContext context) {
    final voters = plan.votedCount;
    final finalDate = _finalDate;

    // Build the main message.
    final String message;
    if (voters == 0) {
      message =
          'Voting has officially closed! No members voted, so the outing '
          'stays on the proposed date of ${_dateAndTime(finalDate)}.';
    } else {
      final members = voters == 1 ? 'member' : 'members';
      message =
          'Voting has officially closed! A total of $voters $members '
          'participated in the voting. Based on the final results, we have '
          'decided to proceed with the outing on ${_dateAndTime(finalDate)}.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.bannerGradient,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.partyPopper,
                  size: 20,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Text('Voting results', style: AppText.h3)),
              const AppChip('FINAL', tone: ChipTone.green),
            ],
          ),
          const SizedBox(height: 12),

          // Main message
          Text(
            message,
            style: AppText.body.copyWith(
              fontSize: 13,
              height: 1.45,
              color: const Color(0xFFDDDDDD),
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),

          // Quick facts
          _ResultRow(
            icon: LucideIcons.clock,
            label: 'Voting closed',
            value: _dateAndTime(_closedAt),
          ),
          _ResultRow(
            icon: LucideIcons.users,
            label: 'Participants',
            value: '$voters of ${plan.memberCount} voted',
          ),
          _ResultRow(
            icon: LucideIcons.calendarCheck,
            label: 'Final date',
            value: _dateAndTime(finalDate),
            last: true,
          ),
        ],
      ),
    );
  }
}

/// One "label ...... value" line inside the result box.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 10),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.lavender),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: AppText.body)),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppText.title.copyWith(fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
