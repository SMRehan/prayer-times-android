import 'dart:convert';


import '../core/engine/rules.dart';
import '../ui/theme/app_theme.dart';
import 'db/app_db.dart';

/// How prayer names are written.
enum PrayerNameScript { urdu, english }

/// The settings milestones 1 and 2 use. Unknown or missing keys fall back
/// to the defaults, so older databases keep working.
class AppSettings {
  const AppSettings({
    this.theme = AppThemeName.classic,
    this.school = School.hanafi,
    this.names = PrayerNameScript.urdu,
    this.urduInterface = false,
    this.adhanOn = true,
    this.autoSilentOn = true,
  });

  final AppThemeName theme;
  final School school;
  final PrayerNameScript names;
  final bool urduInterface;
  final bool adhanOn;
  final bool autoSilentOn;

  static T _enum<T extends Enum>(List<T> values, Object? raw, T fallback) =>
      values.where((v) => v.name == raw).firstOrNull ?? fallback;

  factory AppSettings.fromMap(Map<String, Object?> m) {
    const d = AppSettings();
    return AppSettings(
      theme: _enum(AppThemeName.values, m['theme'], d.theme),
      school: _enum(School.values, m['school'], d.school),
      names: _enum(PrayerNameScript.values, m['names'], d.names),
      urduInterface: m['urduInterface'] as bool? ?? d.urduInterface,
      adhanOn: m['adhanOn'] as bool? ?? d.adhanOn,
      autoSilentOn: m['autoSilentOn'] as bool? ?? d.autoSilentOn,
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<AppSettings> watch() {
    return _db.select(_db.settings).watch().map((rows) {
      final m = {for (final r in rows) r.key: jsonDecode(r.value)};
      return AppSettings.fromMap(m);
    });
  }

  Future<void> set(String key, Object value) {
    final stored = value is Enum ? value.name : value;
    return _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: jsonEncode(stored),
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
  }
}
