import 'package:connectivity_plus/connectivity_plus.dart' as plus;

abstract class Connectivity {
  Future<bool> isOnline();
  Future<bool> isWifi();
}

class PlusConnectivity implements Connectivity {
  PlusConnectivity([plus.Connectivity? c]) : _c = c ?? plus.Connectivity();

  final plus.Connectivity _c;

  @override
  Future<bool> isOnline() async {
    final r = await _c.checkConnectivity();
    return r.any((e) => e != plus.ConnectivityResult.none);
  }

  @override
  Future<bool> isWifi() async {
    final r = await _c.checkConnectivity();
    return r.contains(plus.ConnectivityResult.wifi) ||
        r.contains(plus.ConnectivityResult.ethernet);
  }
}
