import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jagagery_mobile/adaptive.dart';
import 'package:jagagery_mobile/api.dart';
import 'package:jagagery_mobile/screens/account.dart';

http.Response _json(int status, Object body) =>
    http.Response(jsonEncode(body), status);

void main() {
  late List<http.Request> requests;
  late http.Response Function() onRequest;
  late http.Response Function() onVerify;
  late http.Response Function() onSignOut;
  late DateTime now;

  setUp(() {
    Api.baseUrlOverride = 'http://api.test';
    Api.authToken = null;
    requests = [];
    now = DateTime(2026);
    onRequest = () =>
        _json(201, {'detail': 'OTP sent.', 'expires_in': 300, 'resend_in': 75});
    onVerify = () => _json(200, {
      'token': 'tok',
      'customer': {'id': 1, 'phone': '+919000000001', 'name': ''},
    });
    onSignOut = () => http.Response('', 204);
  });
  tearDown(() {
    Api.baseUrlOverride = null;
    Api.authToken = null;
    Api.signedInPhone = null;
  });

  Future<void> withServer(Future<void> Function() body) => http.runWithClient(
    body,
    () => MockClient((request) async {
      requests.add(request);
      return switch (request.url.path) {
        '/api/auth/otp/request/' => onRequest(),
        '/api/auth/otp/verify/' => onVerify(),
        '/api/auth/sign-out/' => onSignOut(),
        final path => throw StateError('unexpected call $path'),
      };
    }),
  );

  Future<void> open(WidgetTester tester, TargetPlatform platform) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final screen = PlatformScope(
      platform: platform,
      child: AccountScreen(clock: () => now),
    );
    await tester.pumpWidget(
      platform == TargetPlatform.iOS
          ? CupertinoApp(home: screen)
          : MaterialApp(home: screen),
    );
  }

  Future<void> pass(WidgetTester tester, int seconds) async {
    now = now.add(Duration(seconds: seconds));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> askForCode(
    WidgetTester tester, [
    String phone = '90000 00001',
  ]) async {
    await tester.enterText(find.byType(EditableText), phone);
    await tester.pump();
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();
  }

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    final name = platform.name;

    testWidgets('$name counts down the seconds the server gave', (
      tester,
    ) async {
      await withServer(() async {
        await open(tester, platform);
        await askForCode(tester);
        expect(jsonDecode(requests.single.body), {'phone': '+919000000001'});
        expect(find.text('Resend in 1:15'), findsOneWidget);
        // The phone slept while the customer read the message.
        await pass(tester, 70);
        expect(find.text('Resend in 0:05'), findsOneWidget);
        await pass(tester, 5);
        expect(find.text('Resend code'), findsOneWidget);
        await tester.tap(find.text('Resend code'));
        await tester.pumpAndSettle();
        expect(requests, hasLength(2));
        await pass(tester, 75);
      });
    });

    testWidgets('$name shows a limit in the words of the server', (
      tester,
    ) async {
      onRequest = () => _json(429, {
        'detail': 'Too many codes for this number. Please try again later.',
        'retry_after': 1800,
      });
      await withServer(() async {
        await open(tester, platform);
        await askForCode(tester);
        expect(
          find.text('Too many codes for this number. Please try again later.'),
          findsOneWidget,
        );
        expect(find.text('New code in 30:00'), findsOneWidget);
        // The limit is for that number, so another number can try.
        await tester.enterText(find.byType(EditableText), '9000000002');
        await tester.pump();
        expect(find.text('Send code'), findsOneWidget);
        expect(find.textContaining('Too many codes'), findsNothing);
      });
    });

    testWidgets('$name signs out on the server too', (tester) async {
      Api.authToken = 'tok';
      await withServer(() async {
        await open(tester, platform);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
      });
      expect(requests.single.headers['Authorization'], 'Token tok');
      expect(Api.isSignedIn, isFalse);
      expect(find.text('Password-free sign in'), findsOneWidget);
      expect(find.textContaining('did not confirm'), findsNothing);
    });
  }

  testWidgets('signs in with what was entered, and leaves nothing behind', (
    tester,
  ) async {
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await askForCode(tester);
      await tester.enterText(find.byType(EditableText), '123456');
      await tester.tap(find.byType(Checkbox).first);
      await tester.pump();
      await tester.tap(find.text('Verify & continue'));
      await tester.pump();
      await tester.pump();
      expect(jsonDecode(requests.last.body), {
        'phone': '+919000000001',
        'code': '123456',
        'consent_fulfilment': true,
        'consent_marketing': false,
      });
      expect(Api.authToken, 'tok');
      expect(find.text('+919000000001'), findsOneWidget);

      await tester.tap(find.text('Sign out'));
      await tester.pump(Duration.zero);
      expect(find.text('Six-digit code'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Send code'), findsOneWidget);
      expect(find.text('90000 00001'), findsNothing);

      await askForCode(tester, '9000000002');
      expect(find.text('123456'), findsNothing);
      expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, false);
      await pass(tester, 75);
    });
  });

  testWidgets('keeps to the number the code went to', (tester) async {
    final answer = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await open(tester, TargetPlatform.android);
        await tester.enterText(find.byType(EditableText), '9000000001');
        await tester.pump();
        await tester.tap(find.text('Send code'));
        await tester.pump();
        // The field can still change while the code is being sent.
        await tester.enterText(find.byType(EditableText), '9000000002');
        answer.complete(onRequest());
        await tester.pumpAndSettle();
        await pass(tester, 75);
        await tester.tap(find.text('Resend code'));
        await tester.pump();
        expect(jsonDecode(requests.last.body), {'phone': '+919000000001'});
        await pass(tester, 75);
      },
      () => MockClient((request) {
        requests.add(request);
        return answer.future;
      }),
    );
  });

  testWidgets('a new code empties the field, because the old one is dead', (
    tester,
  ) async {
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await askForCode(tester);
      await tester.enterText(find.byType(EditableText), '123456');
      await pass(tester, 75);
      await tester.tap(find.text('Resend code'));
      await tester.pumpAndSettle();
      expect(find.text('123456'), findsNothing);
      await pass(tester, 75);
    });
  });

  testWidgets('a refusal that is not from the shop still has plain words', (
    tester,
  ) async {
    onRequest = () => http.Response('<html>', 429);
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await askForCode(tester);
    });
    expect(
      find.text('Could not send the code. Please try again later.'),
      findsOneWidget,
    );
    expect(find.text('New code in 0:30'), findsOneWidget);
    await pass(tester, 30);
  });

  testWidgets('says so when the shop was not reached to end the session', (
    tester,
  ) async {
    Api.authToken = 'tok';
    onSignOut = () => throw http.ClientException('offline');
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
    });
    expect(Api.isSignedIn, isFalse);
    expect(
      find.text(
        'You are signed out on this device, but the shop did not confirm that the session has ended.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('says that it is signing out while the shop has not answered', (
    tester,
  ) async {
    Api.authToken = 'tok';
    final answer = Completer<http.Response>();
    await http.runWithClient(() async {
      await open(tester, TargetPlatform.android);
      await tester.tap(find.text('Sign out'));
      await tester.pump();
      expect(Api.isSignedIn, isFalse);
      expect(find.text('Signing out…'), findsOneWidget);
      answer.complete(http.Response('', 204));
      await tester.pumpAndSettle();
      expect(find.text('Send code'), findsOneWidget);
    }, () => MockClient((_) => answer.future));
  });

  testWidgets(
    'the sign-out button tells other screens that the customer left',
    (tester) async {
      Api.authToken = 'tok';
      Api.signedInPhone = '+919000000001';
      final before = Api.signOutCount;
      await withServer(() async {
        await open(tester, TargetPlatform.android);
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
      });
      expect(Api.signOutCount, before + 1);
      expect(Api.signedInPhone, isNull);
    },
  );

  testWidgets('a session that had already ended is a normal sign-out', (
    tester,
  ) async {
    Api.authToken = 'old';
    onSignOut = () => _json(401, {'detail': 'Invalid or expired token.'});
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
    });
    expect(find.textContaining('did not confirm'), findsNothing);
  });

  testWidgets('a number that is no Indian mobile never reaches the server', (
    tester,
  ) async {
    await withServer(() async {
      await open(tester, TargetPlatform.android);
      await askForCode(tester, '5000000001');
    });
    expect(find.text('Enter a 10-digit Indian mobile number.'), findsOneWidget);
    expect(requests, isEmpty);
  });

  for (final words in [
    'That code is not right. You have 3 tries left.',
    'Too many wrong tries. Ask for a new code.',
    'This code has expired. Ask for a new one.',
  ]) {
    testWidgets('shows "$words" and stays on the code', (tester) async {
      onVerify = () => _json(400, {'detail': words});
      await withServer(() async {
        await open(tester, TargetPlatform.android);
        await askForCode(tester);
        await tester.enterText(find.byType(EditableText), '123456');
        await tester.tap(find.byType(Checkbox).first);
        await tester.pump();
        await tester.tap(find.text('Verify & continue'));
        await tester.pump();
        await tester.pump();
        expect(find.text(words), findsOneWidget);
        expect(Api.isSignedIn, isFalse);
        await pass(tester, 75);
      });
    });
  }
}
