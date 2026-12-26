import 'dart:io';

/// Enforces a hard offline / optional-LAN-only network boundary across the
/// entire Dart VM. Loopback (`127.0.0.1`, `::1`, `localhost`) and private LAN
/// endpoints (RFC1918, link-local, unique-local IPv6, `.local` mDNS, and
/// single-label LAN hostnames such as `nas`) remain permitted for the local
/// audio proxy, SMB/WebDAV/HTTP LAN storage, DLNA, and Mornye Link. Every
/// external internet host or public IP address is rejected before DNS or TCP.
class OfflineLanHttpOverrides extends HttpOverrides {
  OfflineLanHttpOverrides();

  static void install() {
    HttpOverrides.global = OfflineLanHttpOverrides();
  }

  /// Returns true only when [uri]'s host is loopback or private LAN.
  static bool isAllowedUri(Uri uri) => isAllowedOfflineOrLanHost(uri.host);

  /// Returns true only for loopback or private LAN hosts/IPs.
  static bool isAllowedOfflineOrLanHost(String rawHost) {
    var host = rawHost.trim().toLowerCase();
    if (host.isEmpty) return false;
    if (host.startsWith('[') && host.endsWith(']')) {
      host = host.substring(1, host.length - 1);
    }
    final zoneIndex = host.indexOf('%');
    final bareHost = zoneIndex >= 0 ? host.substring(0, zoneIndex) : host;
    if (bareHost.isEmpty) return false;

    if (bareHost == 'localhost' ||
        bareHost.endsWith('.local') ||
        bareHost.endsWith('.lan') ||
        bareHost.endsWith('.home') ||
        bareHost.endsWith('.internal') ||
        bareHost.endsWith('.home.arpa')) {
      return true;
    }

    final parsed = InternetAddress.tryParse(bareHost);
    if (parsed != null) {
      return isPrivateOrLoopbackAddress(parsed);
    }

    // Single-label local network names (e.g., `nas`, `openwrt`, `mediaserver`)
    // have no TLD dot; public internet domains always contain at least one dot.
    if (!bareHost.contains('.')) {
      return true;
    }

    return false;
  }

  static bool isPrivateOrLoopbackAddress(InternetAddress address) {
    if (address.isLoopback || address.isLinkLocal || address.isMulticast) {
      return true;
    }
    final bytes = address.rawAddress;
    if (address.type == InternetAddressType.IPv4 && bytes.length == 4) {
      return _isPrivateIpv4Bytes(bytes[0], bytes[1]);
    }
    if (address.type == InternetAddressType.IPv6 && bytes.length == 16) {
      // Unique local IPv6 (`fc00::/7`).
      if ((bytes[0] & 0xfe) == 0xfc) return true;
      // Unspecified `::`.
      if (bytes.every((b) => b == 0)) return true;
      // IPv4-mapped IPv6 (`::ffff:a.b.c.d`).
      var mapped = bytes[10] == 0xff && bytes[11] == 0xff;
      for (var i = 0; i < 10 && mapped; i++) {
        if (bytes[i] != 0) mapped = false;
      }
      if (mapped) {
        return bytes[12] == 127 ||
            (bytes[12] == 169 && bytes[13] == 254) ||
            _isPrivateIpv4Bytes(bytes[12], bytes[13]);
      }
    }
    return false;
  }

  static bool _isPrivateIpv4Bytes(int b0, int b1) {
    if (b0 == 10 || b0 == 127 || b0 == 0) return true;
    if (b0 == 172 && b1 >= 16 && b1 <= 31) return true;
    if (b0 == 192 && b1 == 168) return true;
    if (b0 == 169 && b1 == 254) return true;
    return false;
  }

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _OfflineLanHttpClient(super.createHttpClient(context));
  }
}

class _OfflineLanHttpClient implements HttpClient {
  _OfflineLanHttpClient(this._inner);

  final HttpClient _inner;

  Never _reject(String host) {
    throw SocketException(
      'Offline local mode: external network access to "$host" is disabled',
    );
  }

  void _checkHost(String host) {
    if (!OfflineLanHttpOverrides.isAllowedOfflineOrLanHost(host)) {
      _reject(host);
    }
  }

  void _checkUri(Uri url) {
    final scheme = url.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      _reject(url.toString());
    }
    _checkHost(url.host);
  }

  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) {
    _checkHost(host);
    return _inner.open(method, host, port, path);
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    _checkUri(url);
    return _inner.openUrl(method, url);
  }

  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      open('get', host, port, path);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('get', url);

  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      open('post', host, port, path);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('post', url);

  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      open('put', host, port, path);

  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('put', url);

  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      open('delete', host, port, path);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('delete', url);

  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      open('patch', host, port, path);

  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('patch', url);

  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      open('head', host, port, path);

  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('head', url);

  @override
  bool get autoUncompress => _inner.autoUncompress;

  @override
  set autoUncompress(bool value) => _inner.autoUncompress = value;

  @override
  Duration? get connectionTimeout => _inner.connectionTimeout;

  @override
  set connectionTimeout(Duration? value) => _inner.connectionTimeout = value;

  @override
  Duration get idleTimeout => _inner.idleTimeout;

  @override
  set idleTimeout(Duration value) => _inner.idleTimeout = value;

  @override
  int? get maxConnectionsPerHost => _inner.maxConnectionsPerHost;

  @override
  set maxConnectionsPerHost(int? value) => _inner.maxConnectionsPerHost = value;

  @override
  String? get userAgent => _inner.userAgent;

  @override
  set userAgent(String? value) => _inner.userAgent = value;

  @override
  void addCredentials(
    Uri url,
    String realm,
    HttpClientCredentials credentials,
  ) {
    _checkUri(url);
    _inner.addCredentials(url, realm, credentials);
  }

  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) {
    _checkHost(host);
    _inner.addProxyCredentials(host, port, realm, credentials);
  }

  @override
  set authenticate(
    Future<bool> Function(Uri url, String scheme, String? realm)? f,
  ) => _inner.authenticate = f;

  @override
  set authenticateProxy(
    Future<bool> Function(String host, int port, String scheme, String? realm)?
    f,
  ) => _inner.authenticateProxy = f;

  @override
  set badCertificateCallback(
    bool Function(X509Certificate cert, String host, int port)? callback,
  ) => _inner.badCertificateCallback = callback;

  @override
  set connectionFactory(
    Future<ConnectionTask<Socket>> Function(
      Uri url,
      String? proxyHost,
      int? proxyPort,
    )?
    f,
  ) => _inner.connectionFactory = f;

  @override
  set findProxy(String Function(Uri url)? f) => _inner.findProxy = f;

  @override
  set keyLog(void Function(String line)? callback) => _inner.keyLog = callback;

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
