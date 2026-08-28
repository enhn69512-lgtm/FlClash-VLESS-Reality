import 'dart:convert';
import 'dart:typed_data';

import 'package:fl_clash/common/yaml.dart';

const Set<String> vlessUriSchemes = {'vless', 'flclashvless'};
const vlessProxyGroupName = 'VLESS';
const defaultVlessRealityClientVersion = '26.7.28';
const _supportedVlessTransports = {
  'tcp',
  'ws',
  'http',
  'httpupgrade',
  'h2',
  'grpc',
  'xhttp',
};

bool hasVlessUriScheme(String input) {
  return RegExp(
    r'^(vless|flclashvless)(?:\\)?://',
    caseSensitive: false,
  ).hasMatch(input.trim());
}

class VlessUri {
  const VlessUri._({
    required this.source,
    required this.scheme,
    required this.uuid,
    required this.server,
    required this.port,
    required this.name,
    required this.queryParameters,
  });

  final String source;
  final String scheme;
  final String uuid;
  final String server;
  final int port;
  final String name;
  final Map<String, String> queryParameters;

  String get security => _value(['security'])?.toLowerCase() ?? 'none';

  String get encryption => _value(['encryption']) ?? 'none';

  String? get flow {
    final value = _value(['flow']);
    return value == null || value.isEmpty ? null : value.toLowerCase();
  }

  String get transport => _value(['type'])?.toLowerCase() ?? 'tcp';

  String? get headerType {
    final value = _value(['headerType']);
    return value == null || value.isEmpty ? null : value.toLowerCase();
  }

  String? get serverName => _value(['sni']);

  String? get clientFingerprint => _value(['fp']);

  List<String> get alpn {
    final value = _value(['alpn']);
    if (value == null || value.isEmpty) return const [];
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  String? get publicKey => _value(['pbk']);

  String? get shortId => _value(['sid']);

  String? get spiderX => _value(['spx']);

  String? get clientVersion => _value(['client-ver']);

  String? get host => _value(['host']);

  String? get path => _value(['path']);

  String? get method => _value(['method']);

  String? get serviceName => _value(['serviceName']);

  String? get mode => _value(['mode']);

  String? get extra => _value(['extra']);

  String? get ech => _value(['ech']);

  String? get pinnedCertificate => _value(['pcs']);

  String? get verifyCertificateName => _value(['vcn']);

  String? get mldsa65Verify => _value(['pqv']);

  String? get packetEncoding => _value(['packetEncoding'])?.toLowerCase();

  String? get earlyData => _value(['ed']);

  String? get earlyDataHeader => _value(['eh']);

  bool? get skipCertificateVerify {
    final value = _value(['insecure', 'allowInsecure', 'allow_insecure']);
    if (value == null || value.isEmpty) return null;
    return _parseBoolean(value, 'insecure');
  }

  bool get tlsEnabled => security == 'reality' || security.endsWith('tls');

  static VlessUri parse(String input) {
    final normalized = _normalize(input);
    late final Uri uri;
    try {
      uri = Uri.parse(normalized);
    } on FormatException catch (error) {
      throw FormatException('Invalid VLESS URI: ${error.message}');
    }

    final scheme = uri.scheme.toLowerCase();
    if (!vlessUriSchemes.contains(scheme)) {
      throw FormatException('Unsupported VLESS URI scheme: ${uri.scheme}');
    }
    if (!uri.hasAuthority || uri.host.isEmpty) {
      throw const FormatException('VLESS URI must include a server');
    }

    final uuid = uri.userInfo;
    if (uuid.isEmpty || uuid.contains(':') || uuid.contains('@')) {
      throw const FormatException('VLESS URI must include a UUID');
    }

    late final int port;
    try {
      port = uri.port;
    } on FormatException catch (error) {
      throw FormatException('Invalid VLESS port: ${error.message}');
    }
    if (port < 1 || port > 65535) {
      throw const FormatException('VLESS URI must include a valid port');
    }

    late final Map<String, String> queryParameters;
    try {
      queryParameters = Map.unmodifiable(uri.queryParameters);
    } on FormatException catch (error) {
      throw FormatException('Invalid VLESS URI query: ${error.message}');
    }

    late final String fragment;
    try {
      fragment = Uri.decodeComponent(uri.fragment).trim();
    } on FormatException catch (error) {
      throw FormatException('Invalid VLESS name: ${error.message}');
    }

    final result = VlessUri._(
      source: normalized,
      scheme: scheme,
      uuid: uuid,
      server: uri.host,
      port: port,
      name: fragment.isEmpty ? '${uri.host}:$port' : fragment,
      queryParameters: queryParameters,
    );
    result._validateParameters();
    return result;
  }

  static VlessUri? tryParse(String input) {
    try {
      return parse(input);
    } on FormatException {
      return null;
    }
  }

  Map<String, dynamic> toClashProxy({String? proxyName}) {
    final proxy = <String, dynamic>{
      'name': _effectiveProxyName(proxyName),
      'type': 'vless',
      'server': server,
      'port': port,
      'uuid': uuid,
      'udp': true,
      'network': _clashNetwork,
      'encryption': encryption,
    };

    if (flow != null) {
      proxy['flow'] = flow;
    }

    if (tlsEnabled) {
      proxy['tls'] = true;
      proxy['client-fingerprint'] = clientFingerprint ?? 'chrome';
      if (alpn.isNotEmpty) {
        proxy['alpn'] = alpn;
      }
    }

    if (serverName != null) {
      proxy['servername'] = serverName;
    }

    if (skipCertificateVerify != null) {
      proxy['skip-cert-verify'] = skipCertificateVerify;
    }

    if (pinnedCertificate != null) {
      proxy['fingerprint'] = pinnedCertificate;
    }

    if (security == 'reality') {
      final realityOptions = <String, dynamic>{'public-key': publicKey};
      realityOptions['client-ver'] =
          clientVersion ?? defaultVlessRealityClientVersion;
      if (shortId != null) {
        realityOptions['short-id'] = shortId;
      }
      final pqvValue = mldsa65Verify;
      if (pqvValue != null && _isBooleanTrue(pqvValue)) {
        realityOptions['support-x25519mlkem768'] = true;
      }
      proxy['reality-opts'] = realityOptions;
    }

    final echValue = ech;
    if (echValue != null) {
      final echOptions = <String, dynamic>{'enable': true};
      if (!_isBooleanTrue(echValue)) {
        echOptions['config'] = echValue;
      }
      proxy['ech-opts'] = echOptions;
    }

    _addPacketOptions(proxy);
    _addTransportOptions(proxy);
    return proxy;
  }

  Map<String, dynamic> toClashConfig({String? proxyName}) {
    final effectiveName = _effectiveProxyName(proxyName);
    return {
      'proxies': [toClashProxy(proxyName: effectiveName)],
      'proxy-groups': [
        {
          'name': vlessProxyGroupName,
          'type': 'select',
          'proxies': [effectiveName],
        },
      ],
      'rules': ['MATCH,$vlessProxyGroupName'],
    };
  }

  String toClashYaml({String? proxyName}) {
    return yaml.encode(toClashConfig(proxyName: proxyName));
  }

  Uint8List toClashYamlBytes({String? proxyName}) {
    return Uint8List.fromList(utf8.encode(toClashYaml(proxyName: proxyName)));
  }

  String? _value(List<String> names) {
    for (final name in names) {
      final exact = queryParameters[name];
      if (exact != null) return _nonEmpty(exact);
      final lowerName = name.toLowerCase();
      for (final entry in queryParameters.entries) {
        if (entry.key.toLowerCase() == lowerName) {
          return _nonEmpty(entry.value);
        }
      }
    }
    return null;
  }

  String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _effectiveProxyName(String? proxyName) {
    final candidate = (proxyName ?? name).trim();
    if (candidate.isEmpty) return '$server:$port';
    const reservedNames = {
      'DIRECT',
      'REJECT',
      'REJECT-DROP',
      'COMPATIBLE',
      'PASS',
      'PASS-RULE',
      'GLOBAL',
      vlessProxyGroupName,
    };
    if (reservedNames.contains(candidate.toUpperCase())) {
      return '$candidate-VLESS';
    }
    return candidate;
  }

  String get _clashNetwork {
    final value = transport;
    if (value == 'tcp' && headerType == 'http') return 'http';
    if (value == 'http') return 'h2';
    if (value == 'httpupgrade') return 'ws';
    return value;
  }

  void _addPacketOptions(Map<String, dynamic> proxy) {
    switch (packetEncoding) {
      case 'packet':
      case 'packetaddr':
        proxy['packet-addr'] = true;
        break;
      case 'none':
        break;
      default:
        proxy['xudp'] = true;
        break;
    }
  }

  void _addTransportOptions(Map<String, dynamic> proxy) {
    final network = _clashNetwork;
    final currentPath = path ?? '/';
    final currentHost = host;

    switch (network) {
      case 'http':
        final options = <String, dynamic>{
          'path': [currentPath],
        };
        final headers = <String, List<String>>{};
        if (currentHost != null) {
          headers['Host'] = [currentHost];
        }
        if (method != null) {
          options['method'] = method;
        }
        if (headers.isNotEmpty) {
          options['headers'] = headers;
        }
        proxy['http-opts'] = options;
        break;
      case 'h2':
        final options = <String, dynamic>{'path': currentPath};
        if (currentHost != null) {
          options['host'] = [currentHost];
        }
        proxy['h2-opts'] = options;
        break;
      case 'ws':
        final options = <String, dynamic>{'path': currentPath};
        final headers = <String, String>{};
        if (currentHost != null) {
          headers['Host'] = currentHost;
        }
        if (headers.isNotEmpty) {
          options['headers'] = headers;
        }
        final earlyDataValue = earlyData;
        if (earlyDataValue != null) {
          final earlyDataSize = int.parse(earlyDataValue);
          if (transport == 'ws') {
            options['max-early-data'] = earlyDataSize;
            options['early-data-header-name'] =
                earlyDataHeader ?? 'Sec-WebSocket-Protocol';
          } else {
            options['v2ray-http-upgrade'] = true;
            options['v2ray-http-upgrade-fast-open'] = true;
          }
        } else if (transport == 'httpupgrade') {
          options['v2ray-http-upgrade'] = true;
          if (earlyDataHeader != null) {
            options['early-data-header-name'] = earlyDataHeader;
          }
        } else if (earlyDataHeader != null) {
          options['early-data-header-name'] = earlyDataHeader;
        }
        proxy['ws-opts'] = options;
        break;
      case 'grpc':
        final options = <String, dynamic>{};
        if (serviceName != null) {
          options['grpc-service-name'] = serviceName;
        }
        if (options.isNotEmpty) {
          proxy['grpc-opts'] = options;
        }
        break;
      case 'xhttp':
        final options = <String, dynamic>{};
        if (path != null) options['path'] = path;
        if (host != null) options['host'] = host;
        if (mode != null) options['mode'] = mode;
        _addXhttpExtra(options);
        if (options.isNotEmpty) {
          proxy['xhttp-opts'] = options;
        }
        break;
    }
  }

  void _addXhttpExtra(Map<String, dynamic> options) {
    final value = extra;
    if (value == null || value.isEmpty) return;
    dynamic decoded;
    try {
      decoded = jsonDecode(value);
    } on FormatException {
      return;
    }
    if (decoded is! Map) return;
    final source = Map<Object?, Object?>.from(decoded);
    const mappings = {
      'noGRPCHeader': 'no-grpc-header',
      'xPaddingBytes': 'x-padding-bytes',
      'xPaddingObfsMode': 'x-padding-obfs-mode',
      'xPaddingKey': 'x-padding-key',
      'xPaddingHeader': 'x-padding-header',
      'xPaddingPlacement': 'x-padding-placement',
      'xPaddingMethod': 'x-padding-method',
      'uplinkHttpMethod': 'uplink-http-method',
      'sessionPlacement': 'session-placement',
      'sessionKey': 'session-key',
      'seqPlacement': 'seq-placement',
      'seqKey': 'seq-key',
      'uplinkDataPlacement': 'uplink-data-placement',
      'uplinkDataKey': 'uplink-data-key',
      'uplinkChunkSize': 'uplink-chunk-size',
      'scMaxEachPostBytes': 'sc-max-each-post-bytes',
      'scMinPostsIntervalMs': 'sc-min-posts-interval-ms',
    };
    for (final entry in mappings.entries) {
      final item = source[entry.key];
      if (item is String && item.isNotEmpty || item is bool || item is num) {
        options[entry.value] = item;
      }
    }
    final headers = source['headers'];
    if (headers is Map) {
      final converted = <String, String>{};
      for (final entry in headers.entries) {
        if (entry.key is String && entry.value is String) {
          converted[entry.key as String] = entry.value as String;
        }
      }
      if (converted.isNotEmpty) options['headers'] = converted;
    }
  }

  void _validateParameters() {
    _validateSecurity();
    _validateTransport();
    _validateNumericParameters();

    final insecureValue = _value([
      'insecure',
      'allowInsecure',
      'allow_insecure',
    ]);
    if (insecureValue != null) {
      _parseBoolean(insecureValue, 'insecure');
    }

    if (security == 'reality' && publicKey == null) {
      throw const FormatException(
        'VLESS Reality links must include a public key',
      );
    }
    if (security == 'reality') {
      _validateClientVersion();
    }
  }

  void _validateSecurity() {
    const supported = {'none', 'auto', 'tls', 'xtls', 'reality'};
    if (supported.contains(security)) return;
    throw FormatException('Unsupported VLESS security: $security');
  }

  void _validateTransport() {
    if (_supportedVlessTransports.contains(transport)) return;
    throw FormatException('Unsupported VLESS transport: $transport');
  }

  void _validateNumericParameters() {
    final value = earlyData;
    if (value == null || value.isEmpty) return;
    final parsed = int.tryParse(value);
    if (parsed == null || parsed < 0) {
      throw FormatException('Invalid VLESS early data size: $value');
    }
  }

  void _validateClientVersion() {
    final value = clientVersion;
    if (value == null) return;
    final parts = value.split('.');
    if (parts.length != 3) {
      throw FormatException('Invalid VLESS Reality client version: $value');
    }
    var isZero = true;
    for (final part in parts) {
      if (part.isEmpty || !RegExp(r'^\d+$').hasMatch(part)) {
        throw FormatException('Invalid VLESS Reality client version: $value');
      }
      final component = int.tryParse(part);
      if (component == null || component > 255) {
        throw FormatException('Invalid VLESS Reality client version: $value');
      }
      if (component != 0) isZero = false;
    }
    if (isZero) {
      throw FormatException('Invalid VLESS Reality client version: $value');
    }
  }

  static bool _parseBoolean(String value, String parameter) {
    switch (value.toLowerCase()) {
      case '1':
      case 'true':
      case 'yes':
      case 'on':
        return true;
      case '0':
      case 'false':
      case 'no':
      case 'off':
        return false;
      default:
        throw FormatException('Invalid VLESS $parameter value: $value');
    }
  }

  static bool _isBooleanTrue(String value) {
    try {
      return _parseBoolean(value, 'ech');
    } on FormatException {
      return false;
    }
  }

  static String _normalize(String input) {
    final value = input.trim();
    final escapedScheme = RegExp(
      r'^(vless|flclashvless)\\://',
      caseSensitive: false,
    ).firstMatch(value);
    var normalized = escapedScheme == null
        ? value
        : '${escapedScheme.group(1)}://${value.substring(escapedScheme.end)}';

    var authorityEnd = normalized.length;
    final queryIndex = normalized.indexOf('?');
    final fragmentIndex = normalized.indexOf('#');
    if (queryIndex >= 0 && queryIndex < authorityEnd) {
      authorityEnd = queryIndex;
    }
    if (fragmentIndex >= 0 && fragmentIndex < authorityEnd) {
      authorityEnd = fragmentIndex;
    }
    final authority = normalized.substring(0, authorityEnd);
    if (authority.contains(r'\@')) {
      normalized =
          '${authority.replaceAll(r'\@', '@')}${normalized.substring(authorityEnd)}';
    }
    return normalized.replaceAll(r'\.', '.');
  }
}

VlessUri? tryParseVlessUri(String input) {
  return VlessUri.tryParse(input);
}

VlessUri parseVlessUri(String input) {
  return VlessUri.parse(input);
}

bool isVlessUri(String input) {
  return VlessUri.tryParse(input) != null;
}

String vlessUriToClashYaml(String input, {String? proxyName}) {
  return VlessUri.parse(input).toClashYaml(proxyName: proxyName);
}

Uint8List vlessUriToClashYamlBytes(String input, {String? proxyName}) {
  return VlessUri.parse(input).toClashYamlBytes(proxyName: proxyName);
}
