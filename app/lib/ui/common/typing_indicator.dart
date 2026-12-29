import 'package:flutter/material.dart';

/// 等待首个 token 时的指示:三颗渐隐的小点,20 号高,跟一行字一样高。
/// 墨色默认跟主题色走。
class TypingIndicator extends StatelessWidget {
  const TypingIndicator({super.key, this.color});

  /// 指定墨色;默认跟主题色。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 20,
      height: 20,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final alpha in const [0.35, 0.65, 0.35])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: ink.withValues(alpha: alpha), shape: BoxShape.circle),
                  child: const SizedBox(width: 4, height: 4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
