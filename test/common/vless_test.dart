import 'dart:convert';

import 'package:fl_clash/common/vless.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

const realityLink =
    'flclashvless://11111111-1111-4111-8111-111111111111@198.51.100.10:443?encryption=none&flow=xtls-rprx-vision&fp=chrome&pbk=AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA&security=reality&sid=3e02&sni=blog.example.com&spx=%2Fedge&type=tcp#demo-node';

void main() {
  group('VlessUri.parse', () {
    test('parses Reality Vision links and creates Clash YAML', () {
      final link = VlessUri.parse(realityLink);

      expect(link.scheme, 'flclashvless');
      expect(link.uuid, '11111111-1111-4111-8111-111111111111');
      expect(link.server, '198.51.100.10');
      expect(link.port, 443);
      expect(link.name, 'demo-node');
      expect(link.security, 'reality');
      expect(link.flow, 'xtls-rprx-vision');
      expect(link.spiderX, '/edge');

      final proxy = link.toClashProxy();
      expect(proxy['name'], 'demo-node');
      expect(proxy['type'], 'vless');
      expect(proxy['server'], '198.51.100.10');
      expect(proxy['port'], 443);
      expect(proxy['uuid'], '11111111-1111-4111-8111-111111111111');
      expect(proxy['udp'], true);
      expect(proxy['network'], 'tcp');
      expect(proxy['encryption'], 'none');
      expect(proxy['flow'], 'xtls-rprx-vision');
      expect(proxy['tls'], true);
      expect(proxy['client-fingerprint'], 'chrome');
      expect(proxy['servername'], 'blog.example.com');
      expect(proxy['xudp'], true);
      expect(proxy['reality-opts'], {
        'public-key': 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
        'short-id': '3e02',
        'client-ver': '26.7.28',
      });

      final config = loadYaml(link.toClashYaml()) as YamlMap;
      expect(config['proxies'], hasLength(1));
      expect(config['proxy-groups'][0]['name'], 'VLESS');
      expect(config['proxy-groups'][0]['proxies'], ['demo-node']);
      expect(config['rules'], ['MATCH,VLESS']);
      expect(
        config['proxies'][0]['reality-opts']['public-key'],
        'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
      );
    });

    test('accepts a markdown-escaped scheme prefix', () {
      final link = VlessUri.parse(
        r'flclashvless\://uuid@example\.com:443?security=none#demo',
      );

      expect(link.scheme, 'flclashvless');
      expect(link.server, 'example.com');
      expect(
        link.source,
        'flclashvless://uuid@example.com:443?security=none#demo',
      );
    });

    test('accepts an escaped authority separator', () {
      final link = VlessUri.parse(
        r'flclashvless\://uuid\@example\.com:443?security=none#demo',
      );

      expect(link.uuid, 'uuid');
      expect(link.server, 'example.com');
    });

    test('accepts escaped separators in a copied VLESS link', () {
      final link = VlessUri.parse(
        r'flclashvless\://uuid\@example\.com:443?security=reality&pbk=key&sni=blog.api.www\.cloudflare.com#demo',
      );

      expect(link.uuid, 'uuid');
      expect(link.server, 'example.com');
      expect(link.serverName, 'blog.api.www.cloudflare.com');
    });

    test('uses server and port when the fragment is empty', () {
      final link = VlessUri.parse('vless://uuid@example.com:8443?security=tls');

      expect(link.name, 'example.com:8443');
      expect(link.clientFingerprint, isNull);
      expect(link.toClashProxy()['client-fingerprint'], 'chrome');
    });

    test('treats empty optional query values as defaults', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=&type=&fp=',
      );

      expect(link.security, 'none');
      expect(link.transport, 'tcp');
      expect(link.clientFingerprint, isNull);
    });

    test('rejects malformed links', () {
      expect(
        () => VlessUri.parse('https://uuid@example.com:443'),
        throwsFormatException,
      );
      expect(
        () => VlessUri.parse('vless://@example.com:443'),
        throwsFormatException,
      );
      expect(
        () => VlessUri.parse('vless://uuid@example.com'),
        throwsFormatException,
      );
      expect(
        () => VlessUri.parse('vless://uuid@example.com:70000'),
        throwsFormatException,
      );
      expect(
        () =>
            VlessUri.parse('vless://uuid@example.com:443?security=unsupported'),
        throwsFormatException,
      );
      expect(
        () => VlessUri.parse('vless://uuid@example.com:443?ed=not-a-number'),
        throwsFormatException,
      );
      expect(VlessUri.tryParse('vless://uuid@example.com'), isNull);
      expect(isVlessUri(realityLink), isTrue);
      expect(isVlessUri('https://example.com'), isFalse);
    });

    test('rejects unsupported transports and invalid boolean values', () {
      expect(
        () => VlessUri.parse('vless://uuid@example.com:443?type=kcp'),
        throwsFormatException,
      );
      expect(
        () => VlessUri.parse(
          'vless://uuid@example.com:443?security=tls&insecure=maybe',
        ),
        throwsFormatException,
      );
    });

    test('requires a Reality public key and scopes Reality options', () {
      expect(
        () => VlessUri.parse('vless://uuid@example.com:443?security=reality'),
        throwsFormatException,
      );

      final tls = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&pbk=key&sid=01',
      );
      expect(tls.toClashProxy(), isNot(contains('reality-opts')));
    });
  });

  group('VlessUri transport conversion', () {
    test('maps TCP HTTP header transport', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=tcp&headerType=http&host=cdn.example.com&path=%2Fedge&method=POST#http',
      );
      final proxy = link.toClashProxy();

      expect(proxy['network'], 'http');
      expect(proxy['http-opts'], {
        'path': ['/edge'],
        'method': 'POST',
        'headers': {
          'Host': ['cdn.example.com'],
        },
      });
    });

    test('maps HTTP, WebSocket, and gRPC transports', () {
      final h2 = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=http&host=cdn.example.com&path=%2Fh2#h2',
      ).toClashProxy();
      expect(h2['network'], 'h2');
      expect(h2['h2-opts'], {
        'path': '/h2',
        'host': ['cdn.example.com'],
      });

      final ws = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=ws&host=cdn.example.com&path=%2Fws&ed=1024&eh=X-Header#ws',
      ).toClashProxy();
      expect(ws['network'], 'ws');
      expect(ws['ws-opts'], {
        'path': '/ws',
        'headers': {'Host': 'cdn.example.com'},
        'max-early-data': 1024,
        'early-data-header-name': 'X-Header',
      });

      final grpc = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=grpc&serviceName=grpc-demo#grpc',
      ).toClashProxy();
      expect(grpc['network'], 'grpc');
      expect(grpc['grpc-opts'], {'grpc-service-name': 'grpc-demo'});
    });

    test('maps HTTP upgrade to mihomo WebSocket upgrade options', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=httpupgrade&host=cdn.example.com&path=%2Fupgrade#upgrade',
      );
      final proxy = link.toClashProxy();

      expect(proxy['network'], 'ws');
      expect(proxy['ws-opts'], {
        'path': '/upgrade',
        'headers': {'Host': 'cdn.example.com'},
        'v2ray-http-upgrade': true,
      });
    });

    test('maps XHTTP options from query and extra JSON', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&type=xhttp&host=cdn.example.com&path=%2Fapi&mode=auto&extra=%7B%22noGRPCHeader%22%3Atrue%2C%22xPaddingBytes%22%3A%2210-20%22%7D#xhttp',
      );
      final proxy = link.toClashProxy();

      expect(proxy['network'], 'xhttp');
      expect(proxy['xhttp-opts'], {
        'path': '/api',
        'host': 'cdn.example.com',
        'mode': 'auto',
        'no-grpc-header': true,
        'x-padding-bytes': '10-20',
      });
    });

    test('maps TLS flags, ALPN, packet encoding, and ECH', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=tls&alpn=h2%2Chttp%2F1.1&allow_insecure=1&packetEncoding=packet&ech=Y29uZmln#tls',
      );
      final proxy = link.toClashProxy();

      expect(proxy['alpn'], ['h2', 'http/1.1']);
      expect(proxy['skip-cert-verify'], true);
      expect(proxy['packet-addr'], true);
      expect(proxy['ech-opts'], {'enable': true, 'config': 'Y29uZmln'});
    });

    test('does not reject string-valued pqv parameters', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=reality&pbk=key&pqv=some-key#pqv',
      );
      final proxy = link.toClashProxy();

      expect(proxy['reality-opts'], {
        'public-key': 'key',
        'client-ver': '26.7.28',
      });
    });

    test('maps boolean pqv values to mihomo support flag', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=reality&pbk=key&pqv=true#pqv',
      );

      expect(link.toClashProxy()['reality-opts'], {
        'public-key': 'key',
        'client-ver': '26.7.28',
        'support-x25519mlkem768': true,
      });
    });

    test('maps and validates Reality client version', () {
      final link = VlessUri.parse(
        'vless://uuid@example.com:443?security=reality&pbk=key&client-ver=26.3.27#version',
      );

      expect(link.clientVersion, '26.3.27');
      expect(link.toClashProxy()['reality-opts'], {
        'public-key': 'key',
        'client-ver': '26.3.27',
      });

      for (final value in ['26.7', '26.7.256', '26.7.28x', '0.0.0']) {
        expect(
          () => VlessUri.parse(
            'vless://uuid@example.com:443?security=reality&pbk=key&client-ver=$value',
          ),
          throwsFormatException,
        );
      }
    });
  });

  test('helper functions return YAML bytes', () {
    final yaml = vlessUriToClashYaml(realityLink, proxyName: 'custom');
    final bytes = vlessUriToClashYamlBytes(realityLink, proxyName: 'custom');

    expect(loadYaml(yaml)['proxies'][0]['name'], 'custom');
    expect(utf8.decode(bytes), yaml);
  });
}
