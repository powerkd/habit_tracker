import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/swap_text.dart';
import '../../domain/today_logic.dart';

/// 連續天數：0 天僅顯示文字；其餘顯示火焰與本地化文字。
/// 火焰顏色和尺寸依既有天數分級變化，但不使用光暈搶過卡片主內容。
class StreakBadge extends StatefulWidget {
  final int days;

  /// 已本地化的文字，例如 s.streak(days)。
  final String label;
  final TextStyle? style;
  final bool dim;

  const StreakBadge({
    super.key,
    required this.days,
    required this.label,
    required this.style,
    this.dim = false,
  });

  @override
  State<StreakBadge> createState() => _StreakBadgeState();
}

class _StreakBadgeState extends State<StreakBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  double _amplitude = 0.16;

  // 索引對應 streakTier(days) 的 0～4 級。
  static const _colors = [
    Colors.transparent,
    Color(0xFFFF9500), // 1～6
    Color(0xFFFF6B1A), // 7～29
    Color(0xFFFFC107), // 30～99
    Color(0xFFFF2D7A), // 100+
  ];

  static const _sizes = [0.0, 14.0, 15.0, 16.0, 17.0];

  @override
  void didUpdateWidget(covariant StreakBadge oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.days > oldWidget.days &&
        !widget.dim &&
        !MediaQuery.disableAnimationsOf(context)) {
      final leveledUp = streakTier(widget.days) > streakTier(oldWidget.days);
      _amplitude = leveledUp ? 0.26 : 0.16;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tier = streakTier(widget.days);

    if (tier == 0) {
      return SwapText(text: widget.label, style: widget.style);
    }

    final baseColor = _colors[tier];
    final flameColor = widget.dim
        ? baseColor.withValues(alpha: 0.5)
        : baseColor;
    final size = _sizes[tier];
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // 圖示只輔助辨識；由旁邊已本地化的文字提供語意資訊。
    final flame = ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = reduceMotion || widget.dim ? 0.0 : _controller.value;
          final scale = 1 + _amplitude * math.sin(progress * math.pi);
          final tilt = math.sin(progress * math.pi * 3) * 0.12 * (1 - progress);

          return Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scale: scale,
              alignment: Alignment.bottomCenter,
              child: child,
            ),
          );
        },
        child: SizedBox(
          width: size + 2,
          height: size + 2,
          child: Icon(
            Icons.local_fire_department_rounded,
            size: size,
            color: flameColor,
          ),
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        flame,
        const SizedBox(width: 3),
        Flexible(
          child: SwapText(text: widget.label, style: widget.style),
        ),
      ],
    );
  }
}
