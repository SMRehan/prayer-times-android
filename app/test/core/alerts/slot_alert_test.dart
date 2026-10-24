import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/alerts/alert_settings.dart';

void main() {
  test('an adhan alert is the full adhan unless takbeer only is chosen', () {
    expect(const SlotAlert().style, AdhanStyle.full);
    final takbeer = const SlotAlert().copyWith(style: AdhanStyle.takbeer);
    expect(takbeer.style, AdhanStyle.takbeer);
    expect(takbeer.toJson()['style'], 'takbeer');
  });

  test('the style survives saving and loading, and old settings without it mean full', () {
    final back = SlotAlert.fromJson(const SlotAlert(style: AdhanStyle.takbeer).toJson(), const SlotAlert());
    expect(back.style, AdhanStyle.takbeer);
    final old = SlotAlert.fromJson({'type': 'adhan', 'headsUp': 10}, const SlotAlert());
    expect(old.style, AdhanStyle.full);
  });

  test('choosing a sound file keeps the style choice', () {
    final p = const SlotAlert(style: AdhanStyle.takbeer).copyWith(sound: 'content://x', soundName: 'x.mp3');
    expect(p.style, AdhanStyle.takbeer);
  });
}
