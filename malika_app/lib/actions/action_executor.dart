import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:torch_light/torch_light.dart';
import 'package:url_launcher/url_launcher.dart';

import 'phone_action.dart';

class ActionResult {
  const ActionResult(this.ok, this.messageUz);
  final bool ok;
  final String messageUz;

  static const unsupported = ActionResult(false, 'Bu amal bu telefonda mavjud emas.');
}

abstract class ActionExecutor {
  Future<ActionResult> run(PhoneAction a);
}

/// Android tizim oynalari orqali bajaradi. SMS va qo'ng'iroqni Ustoz o'zi tasdiqlaydi.
class AndroidActionExecutor implements ActionExecutor {
  AndroidActionExecutor({this.sendToPc});

  /// Kompyuterdagi Malikaga buyruq yuboradi; ulanmagan bo'lsa `false` qaytaradi.
  final Future<bool> Function(String command)? sendToPc;

  static const _packages = {
    'telegram': 'org.telegram.messenger',
    'whatsapp': 'com.whatsapp',
    'instagram': 'com.instagram.android',
    'youtube': 'com.google.android.youtube',
    'chrome': 'com.android.chrome',
    'gmail': 'com.google.android.gm',
    'xarita': 'com.google.android.apps.maps',
    'maps': 'com.google.android.apps.maps',
    'click': 'air.com.ssdsoftwaresolutions.clickuz',
    'payme': 'uz.dida.payme',
  };

  @override
  Future<ActionResult> run(PhoneAction a) async {
    if (a is PcCommand) {
      final send = sendToPc;
      if (send == null || !await send(a.command)) {
        return const ActionResult(false, 'Kompyuter ulanmagan. Sozlamalar → Kompyuterga ulanish.');
      }
      return const ActionResult(true, 'Buyruq kompyuterga yuborildi.');
    }
    if (!Platform.isAndroid) {
      if (a is OpenUrl) return _url(a.url);
      return ActionResult.unsupported;
    }
    try {
      switch (a) {
        case OpenApp(:final name):
          final pkg = _packages[name.toLowerCase()];
          if (pkg == null) {
            return await _url(Uri.parse('market://search?q=${Uri.encodeComponent(name)}'),
                ok: "$name topilmadi, Play Market'da qidiryapman.");
          }
          await AndroidIntent(action: 'android.intent.action.MAIN', package: pkg,
                  category: 'android.intent.category.LAUNCHER')
              .launch();
          return ActionResult(true, '$name ochildi.');
        case Dial(:final target):
          final number = _number(target);
          await AndroidIntent(action: 'android.intent.action.DIAL',
                  data: number == null ? 'tel:' : 'tel:$number')
              .launch();
          return ActionResult(true,
              number == null ? '$target raqamini tanlang, Ustoz.' : "Raqam terildi, qo'ng'iroqni o'zingiz bosing.");
        case ComposeSms(:final target, :final body):
          final number = _number(target) ?? '';
          await AndroidIntent(action: 'android.intent.action.SENDTO', data: 'smsto:$number',
                  arguments: {'sms_body': body})
              .launch();
          return const ActionResult(true, 'SMS tayyor, "Yuborish"ni o\'zingiz bosing.');
        case SetAlarm(:final hour, :final minute, :final label, :final time):
          await AndroidIntent(action: 'android.intent.action.SET_ALARM', arguments: {
            'android.intent.extra.alarm.HOUR': hour,
            'android.intent.extra.alarm.MINUTES': minute,
            if (label != null) 'android.intent.extra.alarm.MESSAGE': label,
          }).launch();
          return ActionResult(true, "Budilnik $time ga qo'yildi.");
        case OpenUrl(:final url):
          return await _url(url);
        case Torch(:final on):
          on ? await TorchLight.enableTorch() : await TorchLight.disableTorch();
          return ActionResult(true, on ? 'Chiroq yondi.' : "Chiroq o'chdi.");
        case Volume():
          await const AndroidIntent(action: 'android.settings.SOUND_SETTINGS').launch();
          return const ActionResult(true, 'Ovoz sozlamalari ochildi.');
        case PcCommand():
          return ActionResult.unsupported;
      }
    } catch (e) {
      return ActionResult(false, 'Bajarib bo\'lmadi: $e');
    }
  }

  Future<ActionResult> _url(Uri u, {String? ok}) async {
    final launched = await launchUrl(u, mode: LaunchMode.externalApplication);
    return launched ? ActionResult(true, ok ?? 'Sahifa ochildi.') : const ActionResult(false, 'Sahifani ochib bo\'lmadi.');
  }

  static String? _number(String t) {
    final digits = t.replaceAll(RegExp(r'[^0-9+]'), '');
    return digits.replaceAll('+', '').length >= 5 ? digits : null;
  }
}
