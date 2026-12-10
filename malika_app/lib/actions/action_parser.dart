import 'dart:convert';

import 'phone_action.dart';

final _block = RegExp(r'```action\s*([\s\S]*?)```\s*$');

/// AI javobidan oxirgi ```action``` blokini ajratadi. Xato bo'lsa — amal yo'q.
({String text, PhoneAction? action}) parseAiReply(String full) {
  final m = _block.firstMatch(full.trimRight());
  if (m == null) return (text: full, action: null);
  PhoneAction? action;
  try {
    final json = jsonDecode(m.group(1)!.trim());
    if (json is Map<String, dynamic>) action = _fromJson(json);
  } on FormatException {
    action = null;
  }
  if (action == null) return (text: full, action: null);
  return (text: full.trimRight().substring(0, m.start).trim(), action: action);
}

PhoneAction? _fromJson(Map<String, dynamic> j) {
  String? str(String k) {
    final v = j[k];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  int? integer(String k, int min, int max) {
    final v = j[k];
    return v is int && v >= min && v <= max ? v : null;
  }

  switch (j['type']) {
    case 'open_app':
      final n = str('name');
      return n == null ? null : OpenApp(n);
    case 'dial':
      final t = str('target');
      return t == null ? null : Dial(t);
    case 'sms':
      final t = str('target');
      final b = str('body');
      return t == null || b == null ? null : ComposeSms(t, b);
    case 'alarm':
      final h = integer('hour', 0, 23);
      final mi = integer('minute', 0, 59);
      return h == null || mi == null ? null : SetAlarm(h, mi, str('label'));
    case 'open_url':
      final u = Uri.tryParse(str('url') ?? '');
      return u == null || !(u.scheme == 'http' || u.scheme == 'https') || u.host.isEmpty
          ? null
          : OpenUrl(u);
    case 'torch':
      final on = j['on'];
      return on is bool ? Torch(on) : null;
    case 'volume':
      final p = integer('percent', 0, 100);
      return p == null ? null : Volume(p);
    case 'pc':
      final c = str('command');
      return c == null ? null : PcCommand(c);
  }
  return null;
}
