import 'package:connectivity_plus/connectivity_plus.dart';

import '../domain/network.dart';

final class DeviceNetwork implements Network {
  final _source = Connectivity();
  bool _available(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
  @override
  Future<bool> current() async => _available(await _source.checkConnectivity());
  @override
  Stream<bool> get changes =>
      _source.onConnectivityChanged.map(_available).distinct();
}
