import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/alerts/alert_settings.dart';
import '../features/alerts/alert_controller.dart';
import '../features/alerts/alert_log_screen.dart';
import '../features/alerts/alert_settings_screens.dart';
import '../features/sync/sync_controller.dart';
import '../features/shell/about_screen.dart';
import '../core/engine/day_times.dart';
import '../core/engine/prayer.dart';
import '../core/status.dart';
import '../features/calendar_events/calendar_events_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/shell/app_update_controller.dart';
import '../features/qibla/qibla_screen.dart';
import '../features/reminders/reminders_screen.dart';
import '../features/settings/appearance_screen.dart';
import '../features/settings/watch_screen.dart';
import '../features/settings/display_screens.dart';
import '../features/settings/hijri_online_controller.dart';
import '../features/settings/hijri_screen.dart';
import '../features/sky/sky_screen.dart';
import '../features/settings/jamaat_screens.dart';
import '../features/settings/location_screens.dart';
import '../features/settings/rules_screens.dart';
import '../features/shell/simple_screens.dart';
import '../features/timetable/timetable_screen.dart';
import '../features/tracker/calendar_screen.dart';
import '../features/tracker/islamic_dates_screen.dart';
import '../features/tracker/status_list_screen.dart';
import '../features/tracker/mark_link_screen.dart';
import '../features/today/today_screen.dart';
import '../features/widgets/widget_settings_screen.dart';
import '../l10n/app_localizations.dart';
import '../ui/format.dart';
import '../ui/theme/app_theme.dart';
import 'nav_bar.dart';
import 'providers.dart';
import '../ui/haptic.dart';

/// A `YYYY-MM-DD` from a link, or null when it isn't one.
CivilDate? _parseDate(String iso) {
  try {
    return CivilDate.parse(iso);
  } on FormatException {
    return null;
  } on RangeError {
    return null;
  }
}

final _router = GoRouter(
  initialLocation: '/today',
  routes: [
    GoRoute(path: '/welcome', builder: (_, _) => const OnboardingScreen()),
    GoRoute(
      path: '/mark',
      builder: (_, state) => MarkLinkScreen(
        markKey: state.uri.queryParameters['key'] ?? '',
        status: state.uri.queryParameters['status'] ?? '',
      ),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _Shell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/today', builder: (_, _) => const TodayScreen())]),
        StatefulShellBranch(routes: [GoRoute(path: '/qibla', builder: (_, _) => const QiblaScreen())]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/calendar',
            builder: (_, _) => const CalendarScreen(),
            routes: [
              GoRoute(path: 'make-up', redirect: (_, _) => statusListRoute(Status.missed)),
              GoRoute(
                path: 'list',
                builder: (_, state) {
                  final q = state.uri.queryParameters;
                  final from = q['from'] == null ? null : _parseDate(q['from']!);
                  final to = q['to'] == null ? null : _parseDate(q['to']!);
                  return StatusListScreen(
                    key: ValueKey(state.uri.toString()),
                    status: listStatusFromQuery(q['status']),
                    from: from != null && to != null ? from : null,
                    to: from != null && to != null ? to : null,
                    range: ListRange.values.where((r) => r.name == q['range'] && r != ListRange.custom).firstOrNull,
                  );
                },
              ),
              GoRoute(
                path: 'islamic',
                builder: (_, state) => IslamicDatesScreen(month: int.tryParse(state.uri.queryParameters['month'] ?? '')),
              ),
              GoRoute(path: 'timetable', builder: (_, _) => const TimetableScreen()),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/reminders',
            builder: (_, _) => const RemindersScreen(),
            routes: [GoRoute(path: ':id', builder: (_, state) => ReminderEditScreen(id: state.pathParameters['id'] ?? 'new'))],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/more',
            builder: (_, _) => const MoreScreen(),
            routes: [
              GoRoute(path: 'appearance', builder: (_, _) => const AppearanceScreen()),
              GoRoute(path: 'watch', builder: (_, _) => const WatchSettingsScreen()),
              GoRoute(
                path: 'rules',
                builder: (_, _) => const PrayerTimeRulesScreen(),
                routes: [GoRoute(path: 'each', builder: (_, _) => const PrayerRulesScreen())],
              ),
              GoRoute(
                path: 'locations',
                builder: (_, _) => const LocationsScreen(),
                routes: [GoRoute(path: 'search', builder: (_, _) => const LocationSearchScreen())],
              ),
              GoRoute(
                path: 'notifications',
                builder: (_, _) => const NotificationsScreen(),
                routes: [
                  GoRoute(path: 'log', builder: (_, _) => const AlertLogScreen()),
                  GoRoute(
                    path: ':slot',
                    builder: (_, state) =>
                        SlotSoundScreen(slot: AlertSlot.tryParse(state.pathParameters['slot']) ?? AlertSlot.fajr),
                  ),
                ],
              ),
              GoRoute(
                path: 'jamaat',
                builder: (_, _) => const JamaatScreen(),
                routes: [
                  GoRoute(path: 'jumuah', builder: (_, _) => const JumuahEditScreen()),
                  GoRoute(path: 'exception', builder: (_, _) => const JamaatExceptionScreen()),
                  GoRoute(
                    path: ':prayer',
                    builder: (_, state) => JamaatEditScreen(
                      prayer: Prayer.values.where((p) => p.name == state.pathParameters['prayer']).firstOrNull ?? Prayer.fajr,
                    ),
                  ),
                ],
              ),
              GoRoute(
                path: 'auto-silent',
                builder: (_, _) => const AutoSilentScreen(),
                routes: [
                  GoRoute(
                    path: ':slot',
                    builder: (_, state) =>
                        AutoSilentPrayerScreen(slot: AlertSlot.tryParse(state.pathParameters['slot']) ?? AlertSlot.fajr),
                  ),
                ],
              ),
              GoRoute(path: 'sky', builder: (_, _) => const SkyScreen()),
              GoRoute(path: 'hijri', builder: (_, _) => const HijriSettingsScreen()),
              GoRoute(path: 'widgets', builder: (_, _) => const WidgetSettingsScreen()),
              GoRoute(path: 'about', builder: (_, _) => const AboutScreen()),
              GoRoute(path: 'calendar-events', builder: (_, _) => const CalendarEventsScreen()),
              GoRoute(path: 'times-shown', builder: (_, _) => const TimesShownScreen()),
              GoRoute(path: 'language', builder: (_, _) => const LanguageNumbersScreen()),
            ],
          ),
        ]),
      ],
    ),
  ],
);

class _Shell extends ConsumerStatefulWidget {
  const _Shell({required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> {
  late final AppLifecycleListener _life;

  /// The tabs visited before this one, newest last: back goes to where the user came from.
  final List<int> _history = [];
  bool _goingBack = false;

  @override
  void didUpdateWidget(_Shell old) {
    super.didUpdateWidget(old);
    final from = old.shell.currentIndex;
    if (from == widget.shell.currentIndex) return;
    if (_goingBack) {
      _goingBack = false;
      return;
    }
    _history.remove(widget.shell.currentIndex);
    _history.add(from);
  }

  void _back() {
    if (_history.isEmpty) return;
    _goingBack = true;
    widget.shell.goBranch(_history.removeLast());
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _locate);
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  /// "Update automatically": follow the phone when the app opens. Opening the app also rebuilds the widgets'
  /// feed: the stale widget card says "Open the app to update", and coming back from the background used to
  /// leave it as it was.
  void _locate() {
    if (!mounted) return;
    autoUpdateLocation(ref, L.of(context));
    ref.read(alertControllerProvider).schedule();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owed = ref.watch(owedProvider).length;
    final shell = widget.shell;
    return PopScope(
      canPop: _history.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: context.c.bg,
        body: shell,
        bottomNavigationBar: AppNavBar(
          index: shell.currentIndex,
          owed: owed,
          update: ref.watch(appUpdateProvider) != null,
          onSelect: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        ),
      ),
    );
  }
}

class PrayerApp extends ConsumerStatefulWidget {
  const PrayerApp({super.key});

  @override
  ConsumerState<PrayerApp> createState() => _PrayerAppState();
}

class _PrayerAppState extends ConsumerState<PrayerApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back in the app: the Hijri month may have been announced meanwhile, and a new version published.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(hijriOnlineControllerProvider).maybeCheck();
      ref.read(appUpdateControllerProvider).maybeCheck();
      // The watch may have been updated meanwhile.
      ref.invalidate(watchVersionProvider);
    }
  }

  /// The phone's dark mode changed: the theme may follow it, and so do the widgets (their colours are in
  /// the feed).
  @override
  void didChangePlatformBrightness() {
    setState(() {});
    if (ref.read(currentSettingsProvider).followSystem) ref.read(alertControllerProvider).schedule();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(currentSettingsProvider);
    final brightness = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    appTimeFormat = settings.timeFormat;
    Haptic.enabled = settings.haptics;
    ref.watch(alertControllerProvider);
    ref.watch(syncControllerProvider);
    ref.watch(hijriOnlineControllerProvider);
    ref.watch(appUpdateControllerProvider);
    // A new install starts on Welcome once its settings have loaded.
    ref.listen(settingsProvider, (prev, next) {
      final s = next.value;
      if (prev?.value == null && s != null && !s.onboarded) _router.go('/welcome');
    });
    ref.listen(routeRequestProvider, (_, route) {
      if (route == null) return;
      _router.go(route);
      ref.read(routeRequestProvider.notifier).request(null);
    });
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => 'Prayer times',
      theme: buildTheme(settings.effectiveTheme(brightness).palette),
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
