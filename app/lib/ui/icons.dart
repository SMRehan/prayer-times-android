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
  static const chevronUp = 'M6 15l6-6 6 6';
  static const chevronStart = 'M15 6l-6 6 6 6';
  static const chevronEnd = 'M9 6l6 6-6 6';
  static const phone = 'M7 3h10a1 1 0 0 1 1 1v16a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1zM11 18h2';
  static const phoneSilent = 'M9.5 8.5l5 5M14.5 8.5l-5 5';
  static const slash = 'M3 3l18 18';
  static const streak = 'M12 3c.5 3.2 5 5.2 5 10a5 5 0 0 1-10 0c0-2.2 1-3.6 2.2-4.6.2 1.8.9 2.8 2 3.1C10.8 8.4 11.3 5.4 12 3z';
  static const play = 'M8.5 5.5v13l10-6.5z';
  static const stop = 'M7.5 7.5h9v9h-9z';
  static const plus = 'M12 5v14M5 12h14';
  /// A circled "i".
  static const info = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 11v5.5M12 7.8v.01';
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

/// The masjid mark, from the app icon (the Faisal Mosque): a tent-roofed hall between two needle
/// minarets on a platform. Used beside jamaat times and inside the jamaat status glyph.
class MasjidMark extends StatelessWidget {
  const MasjidMark({super.key, required this.color, this.size = 12});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    const svg = '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="$masjidPathData" fill="#000"/></svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size, colorFilter: ColorFilter.mode(color, BlendMode.srcIn)),
    );
  }
}

/// The masjid mark's outline on a 24-unit square (SVG path data).
const masjidPathData = 'M3 20V7.2L3.8 1.6L4.6 7.2V20ZM19.4 20V7.2L20.2 1.6L21 7.2V20ZM5.4 19.2L12 11L18.6 19.2ZM11.6 11.4V9.6H12.4V11.4ZM1.8 19.4H22.2V21.2H1.8Z';

/// The masjid mark as a [Path] on a 24-unit square, for painters.
Path masjidPath() => Path()
  ..addPolygon(const [Offset(3, 20), Offset(3, 7.2), Offset(3.8, 1.6), Offset(4.6, 7.2), Offset(4.6, 20)], true)
  ..addPolygon(const [Offset(19.4, 20), Offset(19.4, 7.2), Offset(20.2, 1.6), Offset(21, 7.2), Offset(21, 20)], true)
  ..addPolygon(const [Offset(5.4, 19.2), Offset(12, 11), Offset(18.6, 19.2)], true)
  ..addPolygon(const [Offset(11.6, 11.4), Offset(11.6, 9.6), Offset(12.4, 9.6), Offset(12.4, 11.4)], true)
  ..addPolygon(const [Offset(1.8, 19.4), Offset(22.2, 19.4), Offset(22.2, 21.2), Offset(1.8, 21.2)], true);
