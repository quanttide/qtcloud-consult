import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/auth/session.dart';
import 'package:qtcloud_consult_studio/screens/login_screen.dart';

AuthClient _auth({
  required List<int> statuses,
  Object body = const {},
  List<Duration> retryDelays = const [Duration.zero],
}) {
  var tokenCalls = 0;
  return AuthClient(
    baseUrl: 'http://auth.test/qtcloud-auth',
    retryDelays: retryDelays,
    client: MockClient((request) async {
      if (request.url.path == '/qtcloud-auth/healthz') {
        return http.Response(
          '{"status":"ok"}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      expect(request.url.path, '/qtcloud-auth/oauth/token');
      expect(request.body, contains('grant_type=password'));
      final status = statuses[tokenCalls.clamp(0, statuses.length - 1)];
      tokenCalls++;
      return http.Response(
        body is String ? body : jsonEncode(body),
        status,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
}

void main() {
  testWidgets('登录成功后回调带出 token 与身份名', (tester) async {
    String? token;
    String? name;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(statuses: [200], body: {'access_token': 'qtpat_test'}),
          onLoggedIn: (value, username) {
            token = value;
            name = username;
          },
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('login-username-field')), 'tester');
    await tester.enterText(find.byKey(const Key('login-password-field')), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(token, 'qtpat_test');
    expect(name, 'tester');
  });

  testWidgets('登录失败照实显示服务端说法，不吞掉', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(statuses: [401], body: {'error': 'invalid_grant'}),
          onLoggedIn: (_, _) => fail('不该登录成功'),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('login-username-field')), 'tester');
    await tester.enterText(find.byKey(const Key('login-password-field')), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(find.textContaining('登录失败（401）'), findsOneWidget);
    expect(find.textContaining('invalid_grant'), findsOneWidget);
  });

  testWidgets('账号系统 504 自动重试，不把 504 露给用户', (tester) async {
    String? token;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(
            statuses: [504, 200],
            body: {'access_token': 'qtpat_test'},
            retryDelays: const [Duration.zero],
          ),
          onLoggedIn: (value, _) => token = value,
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('login-username-field')), 'tester');
    await tester.enterText(find.byKey(const Key('login-password-field')), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(token, 'qtpat_test');
    expect(find.textContaining('504'), findsNothing);
  });

  testWidgets('账号系统持续不可用给友善提示，不露状态码', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(
            statuses: [504],
            body: {'error': 'gateway timeout'},
            retryDelays: const [Duration.zero, Duration.zero],
          ),
          onLoggedIn: (_, _) => fail('不该登录成功'),
        ),
      ),
    );

    await tester.enterText(find.byKey(const Key('login-username-field')), 'tester');
    await tester.enterText(find.byKey(const Key('login-password-field')), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(find.text('账号系统暂时不可用，请稍后重试'), findsOneWidget);
    expect(find.textContaining('504'), findsNothing);
  });

  testWidgets('用户名与密码都必填，空着不提交', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(statuses: [200], body: {'access_token': 'x'}),
          onLoggedIn: (_, _) => fail('空表单不该提交'),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(find.text('用户名不能为空'), findsOneWidget);
    expect(find.text('密码不能为空'), findsOneWidget);
  });
}
