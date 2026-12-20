abstract interface class Network {
  Future<bool> current();
  Stream<bool> get changes;
}
