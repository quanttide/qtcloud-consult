import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/auth/session.dart';
import 'package:qtcloud_consult_studio/screens/login_screen.dart';

AuthClient _auth({required int status, required Object body}) {
  return AuthClient(
    baseUrl: 'http://auth.test/qtcloud-auth',
    client: MockClient((request) async {
      expect(request.url.path, '/qtcloud-auth/oauth/token');
      expect(request.body, contains('grant_type=password'));
      return http.Response(
        body is String ? body : jsonEncode(body),
        status,
        headers: {'content-type': 'application/json'},
      );
    }),
  );
}

void main() {
  testWidgets('登录成功后回调带出 token', (tester) async {
    String? token;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(status: 200, body: {'access_token': 'qtpat_test'}),
          onLoggedIn: (value) => token = value,
        ),
      ),
    );

    await tester.enterText(find.widgetWithText(TextFormField, '用户名'), 'tester');
    await tester.enterText(find.widgetWithText(TextFormField, '密码'), 'secret');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(token, 'qtpat_test');
  });

  testWidgets('登录失败照实显示服务端说法，不吞掉', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(status: 401, body: {'error': 'invalid_grant'}),
          onLoggedIn: (_) => fail('不该登录成功'),
        ),
      ),
    );

    await tester.enterText(find.widgetWithText(TextFormField, '用户名'), 'tester');
    await tester.enterText(find.widgetWithText(TextFormField, '密码'), 'wrong');
    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(find.textContaining('登录失败（401）'), findsOneWidget);
    expect(find.textContaining('invalid_grant'), findsOneWidget);
  });

  testWidgets('用户名与密码都必填，空着不提交', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          auth: _auth(status: 200, body: {'access_token': 'x'}),
          onLoggedIn: (_) => fail('空表单不该提交'),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, '登录'));
    await tester.pumpAndSettle();

    expect(find.text('用户名不能为空'), findsOneWidget);
    expect(find.text('密码不能为空'), findsOneWidget);
  });
}
