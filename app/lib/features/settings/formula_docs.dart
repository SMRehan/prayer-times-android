import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/widgets/pressable.dart';

/// The formula guide (the (i) in the Jamaat rule editor): names, functions, operators and examples. Returns
/// the example the user taps, or null.
Future<String?> showFormulaDocs(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.c.surface,
      builder: (_) => const _FormulaDocs(),
    );

class _FormulaDocs extends StatelessWidget {
  const _FormulaDocs();

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final c = context.c;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 6),
          child: Semantics(header: true, child: Text(text, style: context.type.title.copyWith(color: c.ink))),
        );

    // A code word and what it means: the code in the time face, the meaning in the body face under it.
    Widget def(String code, String meaning) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(code, textDirection: TextDirection.ltr, style: context.type.time.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
            Text(meaning, style: context.type.secondary.copyWith(color: c.ink2)),
          ]),
        );

    Widget example(BuildContext context, String code, String meaning) => Pressable(
          onTap: () => Navigator.of(context).pop(code),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.line),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(code, textDirection: TextDirection.ltr, style: context.type.time.copyWith(color: c.ink, fontWeight: FontWeight.w600)),
              Text(meaning, style: context.type.secondary.copyWith(color: c.ink2)),
            ]),
          ),
        );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(header: true, child: Text(l.fdTitle, style: context.type.title.copyWith(color: c.ink, fontSize: 22))),
          const SizedBox(height: 8),
          Text(l.fdIntro, style: context.type.body.copyWith(color: c.ink2)),
          heading(l.fdNames),
          def('start', l.fdStart),
          def('end', l.fdEnd),
          def('preferred_end', l.fdPreferredEnd),
          def('sunrise  sunset  midnight', l.fdSun),
          def('latest_start_week', l.fdLatestStart),
          def('weekday', l.fdWeekday),
          def('is_friday', l.fdFriday),
          def('day  month', l.fdDate),
          def('fajr_start  asr_end  ...', l.fdPrayerTimes),
          def('dhuhr_jamaat  ...', l.fdJamaats),
          heading(l.fdFunctions),
          def('ceil(x, step)  floor(x, step)  round(x, step)', l.fdRound),
          def('min(a, b)  max(a, b)  abs(x)  clamp(x, low, high)', l.fdMinMax),
          def('at(hour, minute)', l.fdAt),
          heading(l.fdOperators),
          def('+  -  *  /  //  %  **', l.fdMath),
          def('==  !=  <  <=  >  >=  and  or  not', l.fdCompare),
          def('a if condition else b', l.fdIf),
          heading(l.fdExamples),
          example(context, 'ceil(start, 15) + 15', l.fdEx1),
          example(context, 'floor(end - 60, 5)', l.fdEx2),
          example(context, 'maghrib_jamaat + 10', l.fdEx3),
          example(context, 'at(13, 30) if is_friday else ceil(start, 15) + 15', l.fdEx4),
          example(context, 'floor(latest_start_week, 5) + 10', l.fdEx5),
          const SizedBox(height: 4),
          Text(l.fdNote, style: context.type.secondary.copyWith(color: c.ink2)),
        ]),
      ),
    );
  }
}
