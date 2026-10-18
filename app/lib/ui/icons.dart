import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Icons drawn on the boards (2px stroke, 24 viewBox). Each is a path `d`.
abstract final class AppIcons {
  static const today = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 7v5l3 2';
  static const qibla = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M15.5 8.5l-2 5-5 2 2-5z';
  static const calendar = 'M6 5h12a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7a2 2 0 0 1 2-2zM4 10h16M9 3v4M15 3v4';
  static const bell = 'M6 9a6 6 0 0 1 12 0c0 6 2.5 8 2.5 8h-17S6 15 6 9zM10.3 20.5a2 2 0 0 0 3.4 0';
  static const more = 'M5 10.5a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3M12 10.5a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3M19 10.5a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3';
  static const pin = 'M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21zM12 7a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5';
  static const chevronDown = 'M6 9l6 6 6-6';
  static const chevronStart = 'M15 6l-6 6 6 6';
  static const chevronEnd = 'M9 6l6 6-6 6';
  static const phone = 'M7 3h10a1 1 0 0 1 1 1v16a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM11 18h2';
  static const phoneSilent = 'M9.5 8.5l5 5M14.5 8.5l-5 5';
  static const slash = 'M3 3l18 18';
  static const alarm = 'M12 5a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 9v4l2 2M5 3L2 6M19 3l3 3';
}

/// A stroked board icon in [color].
class StrokeIcon extends StatelessWidget {
  const StrokeIcon(this.d, {super.key, required this.color, this.size = 22, this.mirror = false});

  final String d;
  final Color color;
  final double size;

  /// Flip in right-to-left layouts (chevrons, back arrows).
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final svg = '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
        '<path d="$d" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>';
    Widget icon = SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
    if (mirror && Directionality.of(context) == TextDirection.rtl) {
      icon = Transform.flip(flipX: true, child: icon);
    }
    return ExcludeSemantics(child: icon);
  }
}

/// The small masjid mark used beside jamaat times.
class MasjidMark extends StatelessWidget {
  const MasjidMark({super.key, required this.color, this.size = 12});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    const svg = '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
        '<path d="M7.5 20v-6a4.5 4.5 0 0 1 9 0v6z" fill="#000"/>'
        '<path d="M12 3v4M3.5 20V10M20.5 20V10M2 21h20" fill="none" stroke="#000" stroke-width="2.2" stroke-linecap="round"/></svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size, colorFilter: ColorFilter.mode(color, BlendMode.srcIn)),
    );
  }
}
