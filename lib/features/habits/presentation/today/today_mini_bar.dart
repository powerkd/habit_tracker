import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../../core/strings.dart';

/// 捲動離開頁首後，顯示簡短的「今天」標題。
/// [offset] 是今天頁列表的捲動位置。
class TodayMiniBar extends StatelessWidget {
  final ValueListenable<double> offset;

  const TodayMiniBar({super.key, required this.offset});

  // 新版 TodayHeader 包含日期、標題與進度摘要；
  // 避免使用者剛開始捲動，就同時看到兩個「今天」標題。
  // 這是依目前頁首高度設定的近似值，並非精確的可見性判斷。
  static const double _fadeStart = 180;
  static const double _fadeDistance = 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final top = MediaQuery.paddingOf(context).top;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ValueListenableBuilder<double>(
        valueListenable: offset,
        builder: (context, value, _) {
          final opacity = reduceMotion
              ? (value >= _fadeStart ? 1.0 : 0.0)
              : ((value - _fadeStart) / _fadeDistance).clamp(0.0, 1.0);

          if (opacity == 0) return const SizedBox.shrink();

          return IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    height: top + 48,
                    padding: EdgeInsets.only(top: top),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          (dark
                                  ? const Color(0xFF000000)
                                  : const Color(0xFFF2F2F7))
                              .withValues(alpha: 0.8),
                      border: Border(
                        bottom: BorderSide(
                          color: (dark ? Colors.white : Colors.black)
                              .withValues(alpha: 0.08),
                          width: 0.5,
                        ),
                      ),
                    ),
                    child: Text(
                      S.of(context).today,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
