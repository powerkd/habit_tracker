import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/check_button.dart';
import '../../../../core/haptics.dart';
import '../../../../core/motion.dart';
import '../../../../core/routes.dart';
import '../../../../core/strings.dart';
import '../../../../core/swap_text.dart';
import '../../../../core/tokens.dart';
import '../../domain/habit_style.dart';
import '../habit_detail_page.dart';
import '../habit_providers.dart';
import 'streak_badge.dart';

/// 拖曳排序時，讓卡片稍微浮起；陰影不包含卡片下方的間距。
Widget habitDragDecorator(Widget child, int index, Animation<double> anim) {
  return AnimatedBuilder(
    animation: anim,
    builder: (ctx, c) {
      final t = Motion.enter.transform(anim.value);
      return Transform.scale(
        scale: 1 + 0.03 * t,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              bottom: Gap.md,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(Radii.card),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18 * t),
                      blurRadius: 20 * t,
                      offset: Offset(0, 6 * t),
                    ),
                  ],
                ),
              ),
            ),
            Material(type: MaterialType.transparency, child: c),
          ],
        ),
      );
    },
    child: child,
  );
}

class HabitCard extends ConsumerStatefulWidget {
  final HabitItem item;
  final bool resting;

  const HabitCard({super.key, required this.item, this.resting = false});

  @override
  ConsumerState<HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends ConsumerState<HabitCard> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  void _openDetail(Color color) {
    final item = widget.item;
    Navigator.push(
      context,
      appRoute(
        HabitDetailPage(
          habitId: item.habit.id!,
          previewIconKey: item.habit.iconKey,
          previewColor: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final item = widget.item;
    final resting = widget.resting;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final color = Color(item.habit.colorValue);
    final done = item.doneToday;

    final target = item.habit.dailyTarget;
    final multi = target > 1;

    final titleColor = resting || done
        ? scheme.onSurfaceVariant
        : scheme.onSurface;

    // 休息日已透過圖示與標題區分，不再疊加文字透明度。
    final subStyle = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      fontSize: 13,
    );

    final status = resting
        ? s.restToday
        : done
        ? s.completed
        : multi
        ? '${item.todayCount}/$target'
        : s.notDone;

    // 左側是一個詳情操作；右側控制項保留獨立語意。
    final detailLabel =
        '${item.habit.name}, ${s.streak(item.currentStreak)}, $status';

    final base = IosColors.of(context).card;
    final cardColor = _down
        ? Color.alphaBlend(
            (dark ? Colors.white : Colors.black).withValues(
              alpha: dark ? 0.08 : 0.06,
            ),
            base,
          )
        : base;

    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: GestureDetector(
        // 一般觸控維持點卡片進詳情；無障礙操作由下方獨立節點提供。
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setDown(true),
        onTapUp: (_) => _setDown(false),
        onTapCancel: () => _setDown(false),
        onTap: () => _openDetail(color),
        child: AnimatedContainer(
          duration: Motion.of(context, Motion.fast),
          curve: Motion.enter,
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(Radii.card),
          ),
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  button: true,
                  label: detailLabel,
                  onTap: () => _openDetail(color),
                  child: ExcludeSemantics(
                    // 可見文字已納入 detailLabel，避免重複朗讀。
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final availableWidth = constraints.maxWidth;
                        final textScale = MediaQuery.textScalerOf(context)
                            .scale(1.0);

                        // 右側多次計數按鈕會佔去較多寬度；
                        // 空間不足時，讓狀態換到下一行，而非縮到難讀。
                        final stackDetails =
                            availableWidth < 230 || textScale >= 1.3;

                        // 極窄版面優先保留習慣名稱與操作按鈕。
                        final showIcon = availableWidth >= 145;

                        return Row(
                          children: [
                            if (showIcon) ...[
                              Hero(
                                tag: 'habit_icon_${item.habit.id}',
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: color.withValues(
                                      alpha: resting ? 0.08 : 0.18,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      Radii.tile,
                                    ),
                                  ),
                                  child: Icon(
                                    iconFor(item.habit.iconKey),
                                    color: resting
                                        ? color.withValues(alpha: 0.5)
                                        : color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _StrikeTitle(
                                    text: item.habit.name,
                                    style:
                                        (theme.textTheme.titleMedium ??
                                                const TextStyle())
                                            .copyWith(color: titleColor),
                                    strike: done && !resting,
                                    lineColor: titleColor,
                                  ),
                                  const SizedBox(height: 2),
                                  if (stackDetails) ...[
                                    SizedBox(
                                      width: double.infinity,
                                      child: StreakBadge(
                                        days: item.currentStreak,
                                        label: s.streak(item.currentStreak),
                                        style: subStyle,
                                        dim: resting,
                                      ),
                                    ),
                                    SizedBox(
                                      width: double.infinity,
                                      child: SwapText(
                                        text: status,
                                        style: subStyle,
                                      ),
                                    ),
                                  ] else
                                    Row(
                                      children: [
                                        Flexible(
                                          child: StreakBadge(
                                            days: item.currentStreak,
                                            label: s.streak(item.currentStreak),
                                            style: subStyle,
                                            dim: resting,
                                          ),
                                        ),
                                        Text(' · ', style: subStyle),
                                        Flexible(
                                          child: SwapText(
                                            text: status,
                                            style: subStyle,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              if (multi)
                _CounterButtons(item: item, color: color, resting: resting)
              else
                _ToggleButton(item: item, color: color, resting: resting),
            ],
          ),
        ),
      ),
    );
  }
}

/// 標題顏色平滑變化；完成時從左到右畫出刪除線。
class _StrikeTitle extends StatelessWidget {
  final String text;
  final TextStyle style;
  final bool strike;
  final Color lineColor;

  const _StrikeTitle({
    required this.text,
    required this.style,
    required this.strike,
    required this.lineColor,
  });

  @override
  Widget build(BuildContext context) {
    final dir = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // 量出單行文字寬度，避免刪除線畫到文字後方的空白。
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 1,
          ellipsis: '…',
          textDirection: dir,
          textScaler: scaler,
        )..layout(maxWidth: constraints.maxWidth);
        final width = painter.width;
        painter.dispose();

        return TweenAnimationBuilder<double>(
          tween: Tween(end: strike ? 1.0 : 0.0),
          duration: Motion.of(context, Motion.normal),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) => CustomPaint(
            foregroundPainter: _StrikePainter(
              progress: value.clamp(0.0, 1.0),
              textWidth: width,
              color: lineColor,
            ),
            child: child,
          ),
          child: AnimatedDefaultTextStyle(
            duration: Motion.of(context, Motion.normal),
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: Text(text),
          ),
        );
      },
    );
  }
}

class _StrikePainter extends CustomPainter {
  final double progress;
  final double textWidth;
  final Color color;

  _StrikePainter({
    required this.progress,
    required this.textWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final y = size.height * 0.55;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, y), Offset(textWidth * progress, y), paint);
  }

  @override
  bool shouldRepaint(covariant _StrikePainter old) =>
      old.progress != progress ||
      old.textWidth != textWidth ||
      old.color != color;
}

/// 單次習慣：點擊後切換完成狀態。
class _ToggleButton extends ConsumerWidget {
  final HabitItem item;
  final Color color;
  final bool resting;

  const _ToggleButton({
    required this.item,
    required this.color,
    required this.resting,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final done = item.doneToday;

    return CheckButton(
      checked: done,
      size: 30,
      color: resting ? color.withValues(alpha: 0.5) : color,
      semanticLabel: done ? s.uncheck : s.check,
      onTap: () => ref
          .read(todayProvider.notifier)
          .toggle(item.habit.id!, item.doneToday),
    );
  }
}

/// 多次習慣：減少次數、顯示進度，或新增一次。
class _CounterButtons extends ConsumerWidget {
  final HabitItem item;
  final Color color;
  final bool resting;

  const _CounterButtons({
    required this.item,
    required this.color,
    required this.resting,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final target = item.habit.dailyTarget;
    final count = item.todayCount;
    final done = item.doneToday;
    final ringColor = resting ? color.withValues(alpha: 0.5) : color;
    final fast = Motion.of(context, Motion.fast);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (count > 0)
          SizedBox(
            width: 44,
            height: 48,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: s.decrease,
              icon: const Icon(Icons.remove_circle_outline, size: 24),
              onPressed: () {
                Haptics.light();
                ref.read(todayProvider.notifier).decrement(item.habit.id!);
              },
            ),
          ),
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            tooltip: done ? s.targetReached : s.tapOnce(count, target),
            onPressed: done
                ? null
                : () {
                    if (count + 1 >= target) {
                      Haptics.medium();
                    } else {
                      Haptics.light();
                    }
                    ref.read(todayProvider.notifier).increment(item.habit.id!);
                  },
            icon: _Pulse(
              trigger: done,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: (count / target).clamp(0.0, 1.0)),
                      duration: Motion.of(context, Motion.normal),
                      curve: Motion.enter,
                      builder: (context, value, _) => CircularProgressIndicator(
                        value: value,
                        strokeWidth: 3.5,
                        backgroundColor: scheme.outline.withValues(alpha: 0.25),
                        color: ringColor,
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: fast,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: animation, child: child),
                    ),
                    child: Icon(
                      done ? Icons.check : Icons.add,
                      key: ValueKey(done),
                      size: 18,
                      color: ringColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// [trigger] 從 false 變 true 時，子元件放大再回彈一次。
/// 系統開啟「減少動態效果」時不播放。
class _Pulse extends StatefulWidget {
  final bool trigger;
  final Widget child;

  const _Pulse({required this.trigger, required this.child});

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 65,
    ),
  ]).animate(_c);

  @override
  void didUpdateWidget(covariant _Pulse old) {
    super.didUpdateWidget(old);
    if (!old.trigger &&
        widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _scale, child: widget.child);
  }
}
