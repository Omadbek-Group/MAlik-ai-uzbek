import 'package:malika_app/settings/settings_store.dart';

class MemorySecretStore implements SecretStore {
  final Map<String, String> data = {};

  @override
  Future<String?> read(String k) async => data[k];

  @override
  Future<void> write(String k, String? v) async {
    if (v == null) {
      data.remove(k);
    } else {
      data[k] = v;
    }
  }
}
