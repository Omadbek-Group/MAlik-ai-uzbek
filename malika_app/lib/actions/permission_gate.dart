import 'package:flutter/material.dart';

import 'phone_action.dart';

/// "Bajaraymi? [Ha] [Yo'q]" oynasi. Javobsiz yopilsa — rad etilgan.
class PermissionGate {
  const PermissionGate();

  Future<bool> confirm(BuildContext context, PhoneAction a) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Text('${a.describeUz()}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Yo'q")),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ha')),
        ],
      ),
    );
    return ok ?? false;
  }
}
