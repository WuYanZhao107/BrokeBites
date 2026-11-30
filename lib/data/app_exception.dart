/// 可以直接展示给用户的错误，[message] 为中文提示。
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 公交服务还没配置（没有 Supabase 或 PTV 密钥）。
class TransitUnavailableException extends AppException {
  const TransitUnavailableException()
      : super('公交数据还没接上：拿到 PTV API key 并部署 Edge Function 后会自动显示。');
}
