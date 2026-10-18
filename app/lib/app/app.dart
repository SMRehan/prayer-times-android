import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/shell/simple_screens.dart';
import '../features/today/today_screen.dart';
import '../l10n/app_localizations.dart';
import '../ui/theme/app_theme.dart';
import 'nav_bar.dart';
import 'providers.dart';

final _router = GoRouter(
  initialLocation: '/today',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/today', builder: (_, _) => const TodayScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/qibla', builder: (_, _) => const QiblaScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/calendar', builder: (_, _) => const CalendarScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/reminders', builder: (_, _) => const RemindersScreen())]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/more',
            builder: (_, _) => const MoreScreen(),
            routes: [
              GoRoute(path: 'appearance', builder: (_, _) => const AppearanceScreen()),
              GoRoute(path: 'rules', builder: (_, _) => const RulesScreen()),
              GoRoute(path: 'locations', builder: (_, _) => const LaterScreen(title: 'Locations', milestone: 5)),
              GoRoute(path: 'notifications', builder: (_, _) => const LaterScreen(title: 'Notifications', milestone: 3)),
              GoRoute(path: 'auto-silent', builder: (_, _) => const LaterScreen(title: 'Auto-silent', milestone: 3)),
              GoRoute(path: 'sky', builder: (_, _) => const LaterScreen(title: 'Sun and moon', milestone: 5)),
            ],
          ),
        ]),
      ],
    ),
  ],
);

class _Shell extends StatelessWidget {
  const _Shell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.bg,
      body: shell,
      bottomNavigationBar: AppNavBar(
        index: shell.currentIndex,
        onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}

class PrayerApp extends ConsumerWidget {
  const PrayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentSettingsProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => 'Prayer times',
      theme: buildTheme(settings.theme.palette),
      themeAnimationDuration: Motion.feedback,
      themeAnimationCurve: Curves.linear,
      locale: settings.urduInterface ? const Locale('ur') : const Locale('en'),
      supportedLocales: L.supportedLocales,
      localizationsDelegates: const [
        L.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
