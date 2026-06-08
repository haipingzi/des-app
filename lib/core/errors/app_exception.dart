sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}

final class NetworkException extends AppException {
  const NetworkException([super.message = '网络连接失败']);
}

final class AuthException extends AppException {
  const AuthException([super.message = '认证失败']);
}

final class DatabaseException extends AppException {
  const DatabaseException([super.message = '本地数据库错误']);
}

final class SyncException extends AppException {
  const SyncException([super.message = '数据同步失败']);
}
