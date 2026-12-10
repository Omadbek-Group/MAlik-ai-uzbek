import 'dart:convert';

class SseEvent {
  const SseEvent(this.event, this.data);
  final String event;
  final String data;
}

/// Server-Sent Events oqimini hodisalarga ajratadi.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  var buffer = '';
  await for (final text in bytes.transform(utf8.decoder)) {
    buffer += text.replaceAll('\r\n', '\n');
    int split;
    while ((split = buffer.indexOf('\n\n')) != -1) {
      final block = buffer.substring(0, split);
      buffer = buffer.substring(split + 2);
      final e = _parseBlock(block);
      if (e != null) yield e;
    }
  }
  final rest = _parseBlock(buffer);
  if (rest != null) yield rest;
}

SseEvent? _parseBlock(String block) {
  var event = '';
  final data = <String>[];
  for (final line in block.split('\n')) {
    if (line.startsWith('event:')) {
      event = line.substring(6).trim();
    } else if (line.startsWith('data:')) {
      final v = line.substring(5);
      data.add(v.startsWith(' ') ? v.substring(1) : v);
    }
  }
  if (data.isEmpty) return null;
  return SseEvent(event, data.join('\n'));
}
