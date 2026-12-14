import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/auth/session.dart';

void main() {
  test('登录页预热走 GET /healthz', () async {
    var warmCalls = 0;
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/qtcloud-auth/healthz');
      warmCalls++;
      return http.Response(
        '{"status":"ok"}',
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthClient(
      baseUrl: 'http://auth.test/qtcloud-auth',
      client: client,
      retryDelays: const [],
    );

    await auth.warmUp();

    expect(warmCalls, 1);
  });

  test('冷启动 504 自动重试，重试时回调唤醒提示', () async {
    var tokenCalls = 0;
    final statuses = <String>[];
    final client = MockClient((request) async {
      tokenCalls++;
      if (tokenCalls < 3) {
        return http.Response('bad gateway', 504);
      }
      return http.Response(
        jsonEncode({'access_token': 'qtpat_test'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthClient(
      baseUrl: 'http://auth.test/qtcloud-auth',
      client: client,
      retryDelays: const [Duration.zero, Duration.zero],
    );

    final token = await auth.login(
      username: 'tester',
      password: 'secret',
      onStatus: statuses.add,
    );

    expect(token, 'qtpat_test');
    expect(tokenCalls, 3);
    expect(statuses, contains('账号系统正在唤醒，请稍候…'));
  });

  test('重试用完报友善错误，不暴露 504', () async {
    var tokenCalls = 0;
    final client = MockClient((_) async {
      tokenCalls++;
      return http.Response('gateway timeout', 504);
    });
    final auth = AuthClient(
      baseUrl: 'http://auth.test/qtcloud-auth',
      client: client,
      retryDelays: const [Duration.zero, Duration.zero],
    );

    await expectLater(
      auth.login(username: 'tester', password: 'secret'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          '账号系统暂时不可用，请稍后重试',
        ),
      ),
    );
    expect(tokenCalls, 3);
  });

  test('401 不重试，照实带回服务端说法', () async {
    var tokenCalls = 0;
    final client = MockClient((_) async {
      tokenCalls++;
      return http.Response(
        jsonEncode({'error': 'invalid_grant'}),
        401,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthClient(
      baseUrl: 'http://auth.test/qtcloud-auth',
      client: client,
      retryDelays: const [Duration.zero, Duration.zero],
    );

    await expectLater(
      auth.login(username: 'tester', password: 'wrong'),
      throwsA(
        isA<AuthException>().having(
          (e) => e.message,
          'message',
          '登录失败（401）：invalid_grant',
        ),
      ),
    );
    expect(tokenCalls, 1);
  });
}
