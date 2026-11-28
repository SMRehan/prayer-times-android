/// A published version of the app, read from the repo's latest GitHub Release.
///
/// CI names the APKs `prayer-times-phone-<build>.apk` and `prayer-times-watch-<build>.apk`, where the
/// build number is the version code the APK was built with, so a release can be compared with what is
/// installed by version code alone (a dev build, code 1, is always behind).
class AppRelease {
  const AppRelease({
    required this.name,
    required this.code,
    required this.pageUrl,
    this.phoneUrl,
    this.watchUrl,
  });

  /// The version people see, from the tag: "v1.1.0" → "1.1.0".
  final String name;

  /// The phone APK's version code.
  final int code;

  /// The release page (what's new).
  final String pageUrl;

  /// Direct downloads of the two APKs, when the release has them.
  final String? phoneUrl;
  final String? watchUrl;

  static final _apk = RegExp(r'^prayer-times-(phone|watch)-(\d+)\.apk$');

  /// The release in GitHub's `releases/latest` answer, or null when it isn't one the app can offer
  /// (a draft or pre-release, or no phone APK on it).
  static AppRelease? parse(Object? json) {
    if (json is! Map) return null;
    if (json['draft'] == true || json['prerelease'] == true) return null;
    final tag = json['tag_name'];
    final page = json['html_url'];
    if (tag is! String || page is! String) return null;
    int? code;
    String? phone, watch;
    for (final a in (json['assets'] as List?) ?? const []) {
      if (a is! Map) continue;
      final m = _apk.firstMatch('${a['name']}');
      final url = a['browser_download_url'];
      if (m == null || url is! String) continue;
      if (m.group(1) == 'phone') {
        phone = url;
        code = int.parse(m.group(2)!);
      } else {
        watch = url;
      }
    }
    if (code == null) return null;
    return AppRelease(name: tag.startsWith('v') ? tag.substring(1) : tag, code: code, pageUrl: page, phoneUrl: phone, watchUrl: watch);
  }

  /// Newer than the installed build with [installedCode].
  bool newerThan(int installedCode) => code > installedCode;

  Map<String, Object?> toJson() => {'name': name, 'code': code, 'page': pageUrl, 'phone': phoneUrl, 'watch': watchUrl};

  static AppRelease? fromJson(Object? m) {
    if (m is! Map) return null;
    final name = m['name'], code = m['code'], page = m['page'];
    if (name is! String || code is! num || page is! String) return null;
    return AppRelease(
      name: name,
      code: code.toInt(),
      pageUrl: page,
      phoneUrl: m['phone'] as String?,
      watchUrl: m['watch'] as String?,
    );
  }
}

/// What a release means for this phone and its watch: which of the two are behind it.
class UpdateOffer {
  const UpdateOffer(this.release, {required this.phone, required this.watch});

  final AppRelease release;

  /// The phone app is older than the release.
  final bool phone;

  /// The watch app is older: a connected watch reported a lower version.
  final bool watch;

  /// Null when neither is behind: nothing to offer. A connected watch that hasn't said which version it runs
  /// (builds before 1.1.1 don't) doesn't count: it might be current, so it gets no card or dot (About still
  /// lets you send it).
  static UpdateOffer? of(AppRelease? release, {int? phoneCode, int? watchCode}) {
    if (release == null || phoneCode == null) return null;
    final phone = release.newerThan(phoneCode);
    final watch = release.watchUrl != null && watchCode != null && release.newerThan(watchCode);
    return phone || watch ? UpdateOffer(release, phone: phone, watch: watch) : null;
  }
}
