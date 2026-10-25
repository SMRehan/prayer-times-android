import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// Draws edge to edge, but keeps scrolled content out from behind the status bar: a strip in the page
/// colour (or [color]) covers the inset at the top.
class TopScrim extends StatelessWidget {
  const TopScrim({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      child,
      Positioned(top: 0, left: 0, right: 0, height: top, child: ColoredBox(color: color ?? context.c.bg)),
    ]);
  }
}
