import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'simple_screens.dart';

/// About: the version, what the app can and cannot promise, and credits.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return PageScaffold(title: l.aboutApp, back: true, children: [
      Note(l.aboutVersion(version)),
      SettingsGroup(title: l.disclaimers, children: [
        Note(l.disclaimerTimes),
        Note(l.disclaimerJamaat),
        Note(l.disclaimerHijri),
        Note(l.disclaimerQibla),
        Note(l.disclaimerLocation),
        Note(l.disclaimerRuling),
      ]),
      SettingsGroup(title: l.credits, children: [
        Note(l.creditIcon),
      ]),
    ]);
  }
}
