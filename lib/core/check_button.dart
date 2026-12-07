import 'package:flutter/material.dart';

import 'haptics.dart';
import 'motion.dart';

class CheckButton extends StatefulWidget {
  final bool checked;
  final Color color;

  /// 圓形按鈕的視覺尺寸；實際觸控範圍至少為 44 × 44。
  final double size;
  final VoidCallback onTap;

  /// 已本地化的操作名稱，例如「打卡」或「取消打卡」。
  final String semanticLabel;

  const CheckButton({
    super.key,
    required this.checked,
    required this.color,
    required this.onTap,
    required this.semanticLabel,
    this.size = 44,
  });

  @override
  State<CheckButton> createState() => _CheckButtonState();
}

class _CheckButtonState extends State<CheckButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // 初次顯示時直接呈現目前狀態，不播放打卡動畫。
    _controller = AnimationController(
      vsync: this,
      duration: Motion.normal,
      value: widget.checked ? 1 : 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // 使用者在頁面開啟期間變更系統設定時，也停止進行中的動畫。
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.checked ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(covariant CheckButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.checked == widget.checked) return;

    // 包含打卡、復原與跨日造成的外部狀態更新。
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.checked ? 1 : 0;
      return;
    }

    _controller.duration = Motion.of(context, Motion.normal);
    widget.checked ? _controller.forward() : _controller.reverse();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    // 打卡用較明顯的回饋；取消打卡用較輕的回饋。
    widget.checked ? Haptics.selection() : Haptics.medium();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final onColor = widget.color.computeLuminance() > 0.6
        ? Colors.black87
        : Colors.white;
    final hitSize = widget.size < 44 ? 44.0 : widget.size;

    // 填色先擴張，勾選圖示稍後淡入。
    final fill = CurvedAnimation(parent: _controller, curve: Motion.enter);
    final icon = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 1.0, curve: Motion.emphasize),
    );

    return Semantics(
      button: true,
      checked: widget.checked,
      label: widget.semanticLabel,
      onTap: _handleTap,
      excludeSemantics: true,
      child: GestureDetector(
        // 觸控由 GestureDetector 處理；無障礙操作由外層 Semantics 處理，
        // 避免產生重複的點擊語意。
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: SizedBox(
          width: hitSize,
          height: hitSize,
          child: Center(
            child: RepaintBoundary(
              child: SizedBox(
                width: widget.size,
                height: widget.size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: scheme.outline.withValues(alpha: 0.5),
                          width: 2,
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    ScaleTransition(
                      scale: fill,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.color,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    FadeTransition(
                      opacity: icon.drive(
                        Tween(
                          begin: 0.0,
                          end: 1.0,
                        ).chain(CurveTween(curve: Curves.easeOut)),
                      ),
                      child: ScaleTransition(
                        scale: icon.drive(Tween(begin: 0.8, end: 1.0)),
                        child: Icon(
                          Icons.check,
                          size: widget.size * 0.55,
                          color: onColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
