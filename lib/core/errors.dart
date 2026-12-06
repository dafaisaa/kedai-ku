abstract class AppException implements Exception {
  const AppException();
}

/// Tidak ada jaringan, timeout, atau server tidak terjangkau.
class NoConnectionException extends AppException {
  const NoConnectionException();
}

/// Token tidak berlaku dan tidak bisa diperpanjang. Pengguna harus masuk lagi.
class SessionExpiredException extends AppException {
  const SessionExpiredException();
}

/// Server menjawab tetapi menolak data atau tindakannya (400, 403, 404, 409, 422).
class RejectedException extends AppException {
  final String message;
  final int? statusCode;
  const RejectedException(this.message, {this.statusCode});
}

/// Server bermasalah (5xx).
class ServerException extends AppException {
  final int statusCode;
  const ServerException(this.statusCode);
}
