/// Exception thrown when TrueTime encounters an error during
/// initialization or time retrieval.
class TrueTimeException implements Exception {
  final String message;

  const TrueTimeException(this.message);

  @override
  String toString() => 'TrueTimeException: $message';
}
