import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/motion.dart';
import '../../../../core/progress_ring.dart';
import '../../../../core/strings.dart';

/// 今天頁的日期、標題與進度摘要。
///
/// 進度不另包一張卡片：以留白和文字層級區分資訊，
/// 讓下方的習慣列表保持畫面的主要操作區域。
class TodayHeader extends StatelessWidget {
  final int scheduledCount;
  final int done;

  const TodayHeader({
    super.key,
    required this.scheduledCount,
    required this.done,
  });

  String _dateText(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMd(locale).format(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasScheduled = scheduledCount > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _dateText(context),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasScheduled ? s.today : s.restToday,
            style: theme.textTheme.headlineLarge?.copyWith(
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 24),
          if (hasScheduled)
            _ProgressSummary(scheduledCount: scheduledCount, done: done)
          else
            Text(
              s.noScheduled,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  final int scheduledCount;
  final int done;

  const _ProgressSummary({required this.scheduledCount, required this.done});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = done / scheduledCount;

    return Semantics(
      label: s.progressLabel(done, scheduledCount),
      excludeSemantics: true,
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: Motion.of(context, Motion.slow),
            curve: Motion.enter,
            builder: (context, value, _) => ProgressRing(
              progress: value,
              child: Text(
                '${(value * 100).round()}%',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.doneOf(done, scheduledCount),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  done == scheduledCount
                      ? s.allDoneEmoji
                      : s.remaining(scheduledCount - done),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
