import 'dart:io';

/// Ishlatish: dart run tool/check_size.dart <aab yo'li> <MB chegara>
/// Chiqish kodi: 0 — sig'adi, 1 — katta, 2 — noto'g'ri argument yoki fayl yo'q.
({bool ok, String message}) checkSize(int bytes, int limitMb) {
  final mb = (bytes / (1024 * 1024)).round();
  return bytes <= limitMb * 1024 * 1024
      ? (ok: true, message: 'OK: $mb MB <= $limitMb MB')
      : (ok: false, message: 'KATTA: $mb MB > $limitMb MB');
}

void main(List<String> args) {
  final limit = args.length == 2 ? int.tryParse(args[1]) : null;
  if (limit == null) {
    stderr.writeln("Ishlatish: dart run tool/check_size.dart <aab yo'li> <MB chegara>");
    exit(2);
  }
  final f = File(args[0]);
  if (!f.existsSync()) {
    stderr.writeln('Fayl topilmadi: ${args[0]}');
    exit(2);
  }
  final r = checkSize(f.lengthSync(), limit);
  stdout.writeln(r.message);
  exit(r.ok ? 0 : 1);
}
