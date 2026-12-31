import 'package:discrete_math_solver/main.dart';
import 'package:discrete_math_solver/ui/models/api_key_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Made up, in the shape of a real key.
const _fakeKey = 'sk-ant-api03-not-a-real-key-wxyz';

/// Fails at everything, as when the Android Keystore is broken.
class _BrokenStorage extends Fake implements FlutterSecureStorage {}

void main() {
  group('ApiKeyStore', () {
    test(
      'storage failures never stop the app or lose the current key',
      () async {
        final store = await ApiKeyStore.load(storage: _BrokenStorage());
        expect(store.key, isNull);
        await expectLater(store.save(_fakeKey), throwsUnimplementedError);
        expect(store.key, isNull); // not reported as saved
      },
    );

    test(
      'key survives a restart until removed, in secure storage only',
      () async {
        SharedPreferences.setMockInitialValues({});
        FlutterSecureStorage.setMockInitialValues({});
        await (await ApiKeyStore.load()).save(_fakeKey);

        final reloaded = await ApiKeyStore.load();
        expect(reloaded.key, _fakeKey);
        expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);

        await reloaded.remove();
        expect((await ApiKeyStore.load()).key, isNull);
      },
    );

    test('rejects text that cannot be a key', () {
      expect(ApiKeyStore.problemWith(_fakeKey), isNull);
      for (final bad in [
        '',
        'hello',
        'sk-ant-',
        '$_fakeKey more',
        '$_fakeKey\n',
      ]) {
        expect(ApiKeyStore.problemWith(bad), isNotNull, reason: bad);
      }
    });
  });

  group('Settings', () {
    Future<ApiKeyStore> open(WidgetTester tester) async {
      usePhoneScreen(tester);
      final store = ApiKeyStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(DiscreteMathApp(apiKey: store));
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      return store;
    }

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    final keyField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );

    testWidgets('AI is off at first; the key row appears only when on', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Claude API key'), findsNothing);
      await tap(tester, 'Gen AI features');
      expect(find.text('Claude API key'), findsOneWidget);
      await tap(tester, 'Gen AI features');
      expect(find.text('Claude API key'), findsNothing);
    });

    testWidgets('enter, then remove a key; it is never shown in full', (
      tester,
    ) async {
      final store = await open(tester);
      await tap(tester, 'Gen AI features');
      await tap(tester, 'Claude API key');
      expect(tester.widget<TextField>(keyField).obscureText, isTrue);
      expect(find.text('Remove'), findsNothing);

      await tester.enterText(keyField, 'oops');
      await tap(tester, 'Save');
      expect(find.textContaining('start with "sk-ant-"'), findsOneWidget);
      expect(store.key, isNull);

      await tester.enterText(keyField, ' $_fakeKey\n'); // as if pasted
      await tap(tester, 'Save');
      expect(store.key, _fakeKey);
      expect(find.text('Set (••••wxyz)'), findsOneWidget);
      expect(find.textContaining(_fakeKey), findsNothing);

      // Reopening does not reveal the saved key.
      await tap(tester, 'Claude API key');
      expect(tester.widget<TextField>(keyField).controller!.text, isEmpty);
      await tap(tester, 'Remove');
      expect(store.key, isNull);
      expect(find.textContaining('Not set'), findsOneWidget);
    });

    testWidgets('says so when the key cannot be saved', (tester) async {
      usePhoneScreen(tester);
      final store = await ApiKeyStore.load(storage: _BrokenStorage());
      addTearDown(store.dispose);
      await tester.pumpWidget(DiscreteMathApp(apiKey: store));
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tap(tester, 'Gen AI features');
      await tap(tester, 'Claude API key');
      await tester.enterText(keyField, _fakeKey);
      await tap(tester, 'Save');
      expect(find.textContaining("couldn't be saved"), findsOneWidget);
      expect(find.textContaining('Not set'), findsOneWidget);
    });
  });
}
