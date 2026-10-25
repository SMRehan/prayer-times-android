import 'package:flutter_test/flutter_test.dart';
import 'package:prayertimes/core/engine/rule_expr.dart';

void main() {
  double eval(String s, [Map<String, num> names = const {}]) =>
      RuleExpression.parse(s).evaluate({for (final e in names.entries) e.key: () => e.value});

  test('arithmetic with Python precedence', () {
    expect(eval('1 + 2 * 3'), 7);
    expect(eval('(1 + 2) * 3'), 9);
    expect(eval('7 // 2'), 3);
    expect(eval('-7 // 2'), -4, reason: 'floor division');
    expect(eval('-7 % 5'), 3, reason: 'the modulo takes the sign of the divisor');
    expect(eval('2 ** 3 ** 2'), 512, reason: 'right-associative');
    expect(eval('-2 ** 2'), -4);
    expect(eval('10 / 4'), 2.5);
  });

  test('round up to 15, then add 15 (the Asr and Isha rule)', () {
    // Start 15:41 = 941 min: up to 945, plus 15 = 960 = 16:00.
    expect(eval('ceil(start, 15) + 15', {'start': 941}), 960);
    expect(eval('ceil(start, 15) + 15', {'start': 945}), 960, reason: 'already on a quarter: no rounding');
    expect(eval('ceil(start, 15) + 15', {'start': 946}), 975);
  });

  test('rounding functions', () {
    expect(eval('floor(947, 5)'), 945);
    expect(eval('ceil(941, 5)'), 945);
    expect(eval('round(947, 5)'), 945);
    expect(eval('round(948, 5)'), 950);
    expect(eval('round(947.5, 5)'), 950, reason: 'halves go up');
    expect(eval('floor(7.9)'), 7);
  });

  test('min, max, abs, clamp and at', () {
    expect(eval('min(5, 3, 9)'), 3);
    expect(eval('max(5, 3, 9)'), 9);
    expect(eval('abs(-4)'), 4);
    expect(eval('clamp(50, 10, 40)'), 40);
    expect(eval('at(13, 30)'), 810);
    expect(eval('at(13)'), 780);
  });

  test('conditions: Python if/else, and/or/not and comparisons', () {
    expect(eval('at(13, 30) if is_friday else 100', {'is_friday': 1}), 810);
    expect(eval('at(13, 30) if is_friday else 100', {'is_friday': 0}), 100);
    expect(eval('1 if 3 > 2 and 2 >= 2 else 0'), 1);
    expect(eval('1 if not (3 > 2) or 1 == 2 else 0'), 0);
    expect(eval('5 or 7'), 5);
    expect(eval('0 or 7'), 7);
    expect(eval('True + True'), 2);
    expect(eval('10 if 1 < 2 else 20 if 1 < 3 else 30'), 10, reason: 'chained');
  });

  test('names are looked up only when used', () {
    var used = 0;
    final v = RuleExpression.parse('1 if True else x').evaluate({'x': () {
      used++;
      return 1;
    }});
    expect(v, 1);
    expect(used, 0);
    expect(RuleExpression.parse('start + end * 2').names, {'start', 'end'});
  });

  test('errors say what is wrong and where', () {
    ExprError err(String s, [Map<String, num> names = const {}]) {
      try {
        eval(s, names);
      } on ExprError catch (e) {
        return e;
      }
      fail('"$s" should not parse and run');
    }

    expect(err('').message, contains('Write a formula'));
    expect(err('1 +').message, contains('ends too soon'));
    expect(err('(1 + 2').message, contains("Expected ')'"));
    expect(err(r'1 $ 2').message, contains(r"Unexpected '$'"));
    expect(err('foo + 1').message, "Unknown name 'foo'");
    expect(err('foo + 1').at, 0);
    expect(err('bar(1)').message, "Unknown function 'bar'");
    expect(err('ceil()').message, contains('takes 1 to 2'));
    expect(err('ceil(5, 0)').message, contains('step above 0'));
    expect(err('1 / 0').message, 'Division by zero');
    expect(err('1 if 2').message, contains("Expected 'else'"));
    expect(err('1 2').message, "Unexpected '2'");
  });
}
