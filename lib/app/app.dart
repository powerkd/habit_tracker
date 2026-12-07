import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_navigator.dart';
import '../core/app_settings.dart';
import '../core/app_shell.dart';
import '../core/day_change_watcher.dart';
import '../core/glass_kit.dart';
import '../core/locale_provider.dart';
import '../core/splash_gate.dart';
import '../features/habits/presentation/habit_providers.dart';
import '../features/settings/settings_providers.dart';

const _appTitle = '習慣追蹤';

/// 統一各平台的頁面轉場樣式，避免切換平台時出現不同的導航動畫。
const _pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
    TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
);

class HabitApp extends ConsumerWidget {
  const HabitApp({super.key});

  /// 日期跨越午夜，或 App 從背景返回後發現日期已變時呼叫。
  ///
  /// 讓日期相關資料重新取得；兩個 provider 是否都需要失效化，
  /// 取決於它們之間是否有相依關係。
  void _onDayChanged(WidgetRef ref) {
    ref.invalidate(habitDetailProvider);
    ref.invalidate(todayProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);

    // 主題設定尚未載入時，先沿用系統的亮／暗色模式。
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;

    final accentChoice = ref.watch(
      appSettingsProvider.select((settings) => settings.accentChoice),
    );

    return MaterialApp(
      title: _appTitle,
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      locale: locale,
      supportedLocales: const [kZh, kEn],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: AppTheme.light(accentChoice.light)
          .copyWith(pageTransitionsTheme: _pageTransitions),
      darkTheme: AppTheme.dark(accentChoice.dark)
          .copyWith(pageTransitionsTheme: _pageTransitions),

      // MaterialApp 的 builder 會包住導航內容，因此這些元件
      // 可以共同作用於 App 的頁面，而不必在每個頁面重複加入。
      builder: (context, child) => DayChangeWatcher(
        onDayChanged: () => _onDayChanged(ref),
        child: GlassBackground(
          child: SplashGate(title: _appTitle, child: child!),
        ),
      ),
      home: const AppShell(),
    );
  }
}
