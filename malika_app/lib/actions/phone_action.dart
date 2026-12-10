/// AI so'ragan telefon amali. Har biri ruxsat oynasida ko'rsatiladi.
sealed class PhoneAction {
  const PhoneAction();

  /// Ruxsat oynasidagi savol (oxirida "?" siz).
  String describeUz();

  Map<String, Object?> toJson();
}

class OpenApp extends PhoneAction {
  const OpenApp(this.name);
  final String name;
  @override
  String describeUz() => '$name ilovasini ochaymi';
  @override
  Map<String, Object?> toJson() => {'type': 'open_app', 'name': name};
}

class Dial extends PhoneAction {
  const Dial(this.target);
  final String target;
  @override
  String describeUz() => "${target}ga qo'ng'iroq qilaymi";
  @override
  Map<String, Object?> toJson() => {'type': 'dial', 'target': target};
}

class ComposeSms extends PhoneAction {
  const ComposeSms(this.target, this.body);
  final String target;
  final String body;
  @override
  String describeUz() => '${target}ga SMS tayyorlaymi: «$body»';
  @override
  Map<String, Object?> toJson() => {'type': 'sms', 'target': target, 'body': body};
}

class SetAlarm extends PhoneAction {
  const SetAlarm(this.hour, this.minute, this.label);
  final int hour;
  final int minute;
  final String? label;
  String get time => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  @override
  String describeUz() => "Budilnikni $time ga qo'yaymi";
  @override
  Map<String, Object?> toJson() => {'type': 'alarm', 'hour': hour, 'minute': minute, 'label': label};
}

class OpenUrl extends PhoneAction {
  const OpenUrl(this.url);
  final Uri url;
  @override
  String describeUz() => '${url.host} sahifasini ochaymi';
  @override
  Map<String, Object?> toJson() => {'type': 'open_url', 'url': url.toString()};
}

class Torch extends PhoneAction {
  const Torch(this.on);
  final bool on;
  @override
  String describeUz() => on ? 'Chiroqni yoqaymi' : "Chiroqni o'chiraymi";
  @override
  Map<String, Object?> toJson() => {'type': 'torch', 'on': on};
}

class Volume extends PhoneAction {
  const Volume(this.percent);
  final int percent;
  @override
  String describeUz() => 'Ovoz sozlamalarini ochaymi ($percent% qilish uchun)';
  @override
  Map<String, Object?> toJson() => {'type': 'volume', 'percent': percent};
}

class PcCommand extends PhoneAction {
  const PcCommand(this.command);
  final String command;
  @override
  String describeUz() => "Kompyuterda «$command» buyrug'ini bajaraymi";
  @override
  Map<String, Object?> toJson() => {'type': 'pc', 'command': command};
}

/// AI'ga beriladigan amallar ro'yxati va formati.
const actionsSystemPrompt = '''
Telefonda amal bajarish kerak bo'lsa, javobing oxirida AYNAN bitta blok yoz:
```action
{"type": "...", ...}
```
Mumkin bo'lgan amallar:
- {"type":"open_app","name":"Telegram"}
- {"type":"dial","target":"Onam yoki +998901234567"}
- {"type":"sms","target":"...","body":"..."}
- {"type":"alarm","hour":7,"minute":30,"label":"..."}
- {"type":"open_url","url":"https://..."}
- {"type":"torch","on":true}
- {"type":"volume","percent":50}
- {"type":"pc","command":"kompyuterdagi Malikaga buyruq"}
Amal kerak bo'lmasa, blok yozma. Ustoz ruxsat bermaguncha amal bajarilmaydi.''';
