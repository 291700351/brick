/// Brick 内置错误码常量。
class ErrCode {
  /// 未分类的 HTTP 网络错误。
  static const int netHttp = -1000;

  /// 网络连接失败。
  static const int netConnect = -1001;

  /// 网络请求超时。
  static const int timeout = -1002;

  /// 数据格式解析失败。
  static const int format = -1003;

  /// 网络请求被取消。
  static const int cancel = -1004;

  /// TLS 证书错误。
  static const int tlsError = -1005;

  /// TLS 握手失败。
  static const int handshakeError = -1006;

  /// JSON 序列化失败。
  static const int jsonSerialize = -1007;

  /// Hive 本地存储错误。
  static const int hive = -3001;

  /// 文件读写错误。
  static const int fileIo = -3002;

  /// 参数错误。
  static const int arg = -2003;

  /// 对象状态错误。
  static const int state = -2004;

  /// 断言失败。
  static const int assertError = -2001;

  /// 类型转换错误。
  static const int type = -2002;

  /// 调用了不存在的方法。
  static const int noMethod = -2005;

  /// 集合并发修改错误。
  static const int modify = -2006;

  /// 内存溢出。
  static const int oom = -2007;

  /// 调用栈溢出。
  static const int stackOverflow = -2008;

  /// Flutter 平台调用错误。
  static const int platform = -4000;

  /// 找不到平台插件。
  static const int missingPlugin = -4001;

  /// Flutter 框架渲染错误。
  static const int flutterFrame = -4002;

  /// Isolate 创建或运行错误。
  static const int isolate = -5001;

  /// AES 加密参数错误。
  static const int aes = -6001;

  /// 未识别的异常。
  static const int unknown = -9999;

  /// HTTP 未授权状态码。
  static const int http401 = 401;

  /// HTTP 禁止访问状态码。
  static const int http403 = 403;

  /// HTTP 资源不存在状态码。
  static const int http404 = 404;
}
