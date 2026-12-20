import '../domain/visit_sync.dart';
import '../domain/visit.dart';

/// Consume the switch when a delivery starts, never on an empty queue poll.
final class FailureSimulator implements VisitEndpoint, FailureSwitch {
  FailureSimulator(this._endpoint);
  final VisitEndpoint _endpoint;
  @override
  bool armed = false;

  @override
  Future<void> put(Visit visit) async {
    if (armed) {
      armed = false;
      throw const DeliveryRejected();
    }
    await _endpoint.put(visit);
  }
}

final class DeliveryRejected implements Exception {
  const DeliveryRejected();
}
