int _counter = 0;

/// A locally unique id: wall clock plus a process-wide counter, so two calls
/// in the same clock tick never collide. Not a UUID; ids only need to be
/// unique inside one device's stores.
String newLocalId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  final seq = (_counter++).toRadixString(16);
  return '$time-$seq';
}
