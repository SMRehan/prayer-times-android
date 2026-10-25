import 'dart:math' as math;

/// A formula that works out a jamaat time, in a small Python-like language with no way to run code:
/// numbers (minutes after midnight), names the app provides (`start`, `end`, ...), `+ - * / // % **`,
/// comparisons, `and or not`, `a if cond else b`, and a few functions (`ceil(x, step)`, `floor`, `round`,
/// `min`, `max`, `abs`, `clamp`, `at(hour, minute)`). `at(13, 30)` is 1:30 PM.
class RuleExpression {
  RuleExpression._(this.source, this._root);

  /// Parses [source]; throws an [ExprError] naming what is wrong and where.
  factory RuleExpression.parse(String source) {
    final p = _Parser(_lex(source), source);
    final root = p.parseAll();
    return RuleExpression._(source, root);
  }

  final String source;
  final _Node _root;

  static final Map<String, RuleExpression> _cache = {};

  /// A parsed formula, kept for the next call (the resolver evaluates it for many days).
  static RuleExpression cached(String source) {
    final hit = _cache[source];
    if (hit != null) return hit;
    if (_cache.length > 64) _cache.clear();
    return _cache[source] = RuleExpression.parse(source);
  }

  /// The formula's value, in minutes. [names] gives each name's value when it is first used (it may throw an
  /// [ExprError] for one that is not available).
  double evaluate(Map<String, num Function()> names) {
    final v = _root.eval(names);
    if (v is bool) return v ? 1 : 0;
    final n = v as num;
    if (n.isNaN || n.isInfinite) throw const ExprError('The result is not a number');
    return n.toDouble();
  }

  /// The names a formula uses (for checking them before evaluating).
  Set<String> get names => _root.names();
}

class ExprError implements Exception {
  const ExprError(this.message, [this.at]);

  final String message;

  /// Where in the formula (0-based), when known.
  final int? at;

  @override
  String toString() => at == null ? message : '$message (at ${at! + 1})';
}

// ── Lexer ────────────────────────────────────────────────────────────────────────────────────────

enum _T { num, name, op, lparen, rparen, comma, end }

class _Tok {
  const _Tok(this.type, this.text, this.at, [this.value = 0]);
  final _T type;
  final String text;
  final int at;
  final double value;
}

List<_Tok> _lex(String s) {
  final out = <_Tok>[];
  var i = 0;
  bool digit(int c) => c >= 48 && c <= 57;
  bool letter(int c) => (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (c == 32 || c == 9 || c == 10 || c == 13) {
      i++;
    } else if (digit(c) || (c == 46 && i + 1 < s.length && digit(s.codeUnitAt(i + 1)))) {
      final from = i;
      while (i < s.length && (digit(s.codeUnitAt(i)) || s.codeUnitAt(i) == 46)) {
        i++;
      }
      final text = s.substring(from, i);
      final v = double.tryParse(text);
      if (v == null) throw ExprError('Not a number: $text', from);
      out.add(_Tok(_T.num, text, from, v));
    } else if (letter(c)) {
      final from = i;
      while (i < s.length && (letter(s.codeUnitAt(i)) || digit(s.codeUnitAt(i)))) {
        i++;
      }
      out.add(_Tok(_T.name, s.substring(from, i), from));
    } else if (c == 40) {
      out.add(_Tok(_T.lparen, '(', i++));
    } else if (c == 41) {
      out.add(_Tok(_T.rparen, ')', i++));
    } else if (c == 44) {
      out.add(_Tok(_T.comma, ',', i++));
    } else {
      // Two-character operators first.
      final two = i + 1 < s.length ? s.substring(i, i + 2) : '';
      if (const ['//', '**', '<=', '>=', '==', '!='].contains(two)) {
        out.add(_Tok(_T.op, two, i));
        i += 2;
      } else if ('+-*/%<>'.contains(s[i])) {
        out.add(_Tok(_T.op, s[i], i));
        i++;
      } else {
        throw ExprError("Unexpected '${s[i]}'", i);
      }
    }
  }
  out.add(_Tok(_T.end, '', s.length));
  return out;
}

// ── Syntax tree ──────────────────────────────────────────────────────────────────────────────────

abstract class _Node {
  Object eval(Map<String, num Function()> names);
  Set<String> names() => {};
}

class _Lit extends _Node {
  _Lit(this.v);
  final Object v;
  @override
  Object eval(Map<String, num Function()> names) => v;
}

class _Name extends _Node {
  _Name(this.name, this.at);
  final String name;
  final int at;
  @override
  Object eval(Map<String, num Function()> names) {
    if (name == 'True') return true;
    if (name == 'False') return false;
    final f = names[name];
    if (f == null) throw ExprError("Unknown name '$name'", at);
    return f();
  }

  @override
  Set<String> names() => name == 'True' || name == 'False' ? {} : {name};
}

double _num(Object v, int at) => v is bool ? (v ? 1 : 0) : (v as num).toDouble();

class _Unary extends _Node {
  _Unary(this.op, this.x, this.at);
  final String op;
  final _Node x;
  final int at;
  @override
  Object eval(Map<String, num Function()> names) {
    final v = x.eval(names);
    return switch (op) {
      'not' => !_truthy(v),
      '-' => -_num(v, at),
      _ => _num(v, at),
    };
  }

  @override
  Set<String> names() => x.names();
}

bool _truthy(Object v) => v is bool ? v : (v as num) != 0;

class _Binary extends _Node {
  _Binary(this.op, this.a, this.b, this.at);
  final String op;
  final _Node a, b;
  final int at;

  @override
  Object eval(Map<String, num Function()> names) {
    // Python's and / or give back an operand, and skip the right side when the left decides.
    if (op == 'and') {
      final l = a.eval(names);
      return _truthy(l) ? b.eval(names) : l;
    }
    if (op == 'or') {
      final l = a.eval(names);
      return _truthy(l) ? l : b.eval(names);
    }
    final x = _num(a.eval(names), at), y = _num(b.eval(names), at);
    switch (op) {
      case '+':
        return x + y;
      case '-':
        return x - y;
      case '*':
        return x * y;
      case '/':
        if (y == 0) throw ExprError('Division by zero', at);
        return x / y;
      case '//':
        if (y == 0) throw ExprError('Division by zero', at);
        return (x / y).floorToDouble();
      case '%':
        if (y == 0) throw ExprError('Division by zero', at);
        // Python's modulo takes the sign of the divisor.
        return x - y * (x / y).floorToDouble();
      case '**':
        return math.pow(x, y).toDouble();
      case '<':
        return x < y;
      case '<=':
        return x <= y;
      case '>':
        return x > y;
      case '>=':
        return x >= y;
      case '==':
        return x == y;
      case '!=':
        return x != y;
    }
    throw ExprError("Unknown operator '$op'", at);
  }

  @override
  Set<String> names() => {...a.names(), ...b.names()};
}

class _Cond extends _Node {
  _Cond(this.then, this.cond, this.otherwise);
  final _Node then, cond, otherwise;
  @override
  Object eval(Map<String, num Function()> names) => _truthy(cond.eval(names)) ? then.eval(names) : otherwise.eval(names);
  @override
  Set<String> names() => {...then.names(), ...cond.names(), ...otherwise.names()};
}

class _Call extends _Node {
  _Call(this.fn, this.args, this.at);
  final String fn;
  final List<_Node> args;
  final int at;

  @override
  Object eval(Map<String, num Function()> names) {
    final v = [for (final a in args) _num(a.eval(names), at)];
    void arity(int lo, int hi) {
      if (v.length < lo || v.length > hi) {
        throw ExprError('$fn() takes ${lo == hi ? '$lo' : '$lo to $hi'} values, not ${v.length}', at);
      }
    }

    double stepOf() {
      final step = v.length > 1 ? v[1] : 1.0;
      if (step <= 0) throw ExprError('$fn() needs a step above 0', at);
      return step;
    }

    switch (fn) {
      case 'ceil':
        arity(1, 2);
        return (v[0] / stepOf()).ceilToDouble() * stepOf();
      case 'floor':
        arity(1, 2);
        return (v[0] / stepOf()).floorToDouble() * stepOf();
      case 'round':
        arity(1, 2);
        // Halves go up, as the jamaat rounding does.
        return (v[0] / stepOf() + 0.5).floorToDouble() * stepOf();
      case 'abs':
        arity(1, 1);
        return v[0].abs();
      case 'min':
        arity(1, 16);
        return v.reduce(math.min);
      case 'max':
        arity(1, 16);
        return v.reduce(math.max);
      case 'clamp':
        arity(3, 3);
        return v[0] < v[1] ? v[1] : (v[0] > v[2] ? v[2] : v[0]);
      case 'at':
        arity(1, 2);
        return v[0] * 60 + (v.length > 1 ? v[1] : 0);
    }
    throw ExprError("Unknown function '$fn'", at);
  }

  @override
  Set<String> names() => {for (final a in args) ...a.names()};
}

// ── Parser (lowest to highest precedence) ─────────────────────────────────────────────────────────

class _Parser {
  _Parser(this.t, this.src);
  final List<_Tok> t;
  final String src;
  var i = 0;

  _Tok get cur => t[i];
  bool isOp(String o) => cur.type == _T.op && cur.text == o;
  bool isWord(String w) => cur.type == _T.name && cur.text == w;

  _Node parseAll() {
    if (t.length == 1) throw const ExprError('Write a formula, for example ceil(start, 15) + 15');
    final n = _ternary();
    if (cur.type != _T.end) throw ExprError("Unexpected '${cur.text}'", cur.at);
    return n;
  }

  _Node _ternary() {
    final then = _or();
    if (isWord('if')) {
      i++;
      final cond = _or();
      if (!isWord('else')) throw ExprError("Expected 'else' after the condition", cur.at);
      i++;
      return _Cond(then, cond, _ternary());
    }
    return then;
  }

  _Node _or() {
    var l = _and();
    while (isWord('or')) {
      final at = cur.at;
      i++;
      l = _Binary('or', l, _and(), at);
    }
    return l;
  }

  _Node _and() {
    var l = _not();
    while (isWord('and')) {
      final at = cur.at;
      i++;
      l = _Binary('and', l, _not(), at);
    }
    return l;
  }

  _Node _not() {
    if (isWord('not')) {
      final at = cur.at;
      i++;
      return _Unary('not', _not(), at);
    }
    return _compare();
  }

  _Node _compare() {
    var l = _sum();
    while (cur.type == _T.op && const ['<', '<=', '>', '>=', '==', '!='].contains(cur.text)) {
      final op = cur.text, at = cur.at;
      i++;
      l = _Binary(op, l, _sum(), at);
    }
    return l;
  }

  _Node _sum() {
    var l = _term();
    while (isOp('+') || isOp('-')) {
      final op = cur.text, at = cur.at;
      i++;
      l = _Binary(op, l, _term(), at);
    }
    return l;
  }

  _Node _term() {
    var l = _unary();
    while (isOp('*') || isOp('/') || isOp('//') || isOp('%')) {
      final op = cur.text, at = cur.at;
      i++;
      l = _Binary(op, l, _unary(), at);
    }
    return l;
  }

  _Node _unary() {
    if (isOp('-') || isOp('+')) {
      final op = cur.text, at = cur.at;
      i++;
      return _Unary(op, _unary(), at);
    }
    return _power();
  }

  _Node _power() {
    final base = _primary();
    if (isOp('**')) {
      final at = cur.at;
      i++;
      // Right-associative, and binds tighter than a unary minus on its left (-2 ** 2 is -4), as in Python.
      return _Binary('**', base, _unary(), at);
    }
    return base;
  }

  _Node _primary() {
    final tok = cur;
    switch (tok.type) {
      case _T.num:
        i++;
        return _Lit(tok.value);
      case _T.lparen:
        i++;
        final n = _ternary();
        if (cur.type != _T.rparen) throw ExprError("Expected ')'", cur.at);
        i++;
        return n;
      case _T.name:
        const reserved = ['if', 'else', 'and', 'or', 'not'];
        if (reserved.contains(tok.text)) throw ExprError("Unexpected '${tok.text}'", tok.at);
        i++;
        if (cur.type == _T.lparen) {
          i++;
          final args = <_Node>[];
          if (cur.type != _T.rparen) {
            args.add(_ternary());
            while (cur.type == _T.comma) {
              i++;
              args.add(_ternary());
            }
          }
          if (cur.type != _T.rparen) throw ExprError("Expected ')'", cur.at);
          i++;
          return _Call(tok.text, args, tok.at);
        }
        return _Name(tok.text, tok.at);
      case _T.end:
        throw ExprError('The formula ends too soon', tok.at);
      default:
        throw ExprError("Unexpected '${tok.text}'", tok.at);
    }
  }
}
