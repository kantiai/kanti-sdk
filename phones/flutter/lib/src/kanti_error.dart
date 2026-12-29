enum KantiErrorCode {
  emptyText,
  synthesisFailed,
  audioError,
  outOfMemory,
}

class KantiException implements Exception {
  final KantiErrorCode code;
  final String message;

  const KantiException(this.code, this.message);

  @override
  String toString() => 'KantiException(${code.name}): $message';
}
