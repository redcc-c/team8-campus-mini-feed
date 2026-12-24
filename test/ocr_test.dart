import 'dart:convert';

import 'package:campus_mini_feed/app.dart';
import 'package:campus_mini_feed/core/bootstrap.dart';
import 'package:campus_mini_feed/data/demo_repository.dart';
import 'package:campus_mini_feed/features/ai/correction_service.dart';
import 'package:campus_mini_feed/features/ai/ocr_screen.dart';
import 'package:campus_mini_feed/features/ai/text_recognizer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// A 1x1 PNG, enough for the preview.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

class _FakeRecognizer implements TextRecognizer {
  _FakeRecognizer({this.text = '도서관 공지\n시험 기간 24시간 개방', this.error});
  final String text;
  final OcrException? error;
  int calls = 0;

  @override
  Future<OcrResult> recognize(String path) async {
    calls++;
    if (error != null) throw error!;
    return OcrResult(
      text: text,
      lines: text.isEmpty ? 0 : text.split('\n').length,
      inferenceMs: 42,
      width: 800,
      height: 600,
    );
  }
}

Future<List<String?>> _openScreen(
  WidgetTester tester,
  TextRecognizer recognizer, {
  int maxLength = 500,
  bool cancelPick = false,
}) async {
  final returned = <String?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => returned.add(
            await Navigator.of(context).push(
              MaterialPageRoute<String>(
                builder: (_) => OcrScreen(
                  recognizer: recognizer,
                  maxLength: maxLength,
                  pickPhoto: (_) async =>
                      cancelPick ? null : (path: '/tmp/a.png', bytes: _png),
                ),
              ),
            ),
          ),
          child: const Text('열기'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('ocr-gallery')));
  await tester.pumpAndSettle();
  return returned;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('campus_mini_feed/text_recognition');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('channel reply is mapped to a result', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'recognize');
      expect(call.arguments, {'path': '/tmp/a.png'});
      return {
        'text': '안녕',
        'lines': 1,
        'inferenceMs': 12.5,
        'width': 10,
        'height': 20,
      };
    });
    final result = await const MlKitTextRecognizer().recognize('/tmp/a.png');
    expect((result.text, result.lines, result.inferenceMs), ('안녕', 1, 12.5));
  });

  test('platform errors keep their code', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'BAD_IMAGE'),
    );
    await expectLater(
      const MlKitTextRecognizer().recognize('/tmp/a.png'),
      throwsA(isA<OcrException>().having((e) => e.code, 'code', 'BAD_IMAGE')),
    );
  });

  test('a platform without OCR reports MISSING', () async {
    await expectLater(
      const MlKitTextRecognizer().recognize('/tmp/a.png'),
      throwsA(isA<OcrException>().having((e) => e.code, 'code', 'MISSING')),
    );
  });

  testWidgets('shows the text and time, and returns the edited text', (
    tester,
  ) async {
    final returned = await _openScreen(tester, _FakeRecognizer());
    expect(find.textContaining('추론 시간 42 ms'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('ocr-text')), '고친 글자');
    await tester.pumpAndSettle();
    await _tap(tester, 'ocr-insert');
    expect(returned, ['고친 글자']);
  });

  testWidgets('repeated measurement excludes the first run', (tester) async {
    final recognizer = _FakeRecognizer();
    await _openScreen(tester, recognizer);
    await _tap(tester, 'ocr-measure');
    expect(recognizer.calls, 11);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('ocr-stats')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('10회 측정: 평균 42.0 ms'), findsOneWidget);
  });

  testWidgets('text over the post limit cannot be inserted', (tester) async {
    await _openScreen(tester, _FakeRecognizer(), maxLength: 5);
    final insert = find.byKey(const ValueKey('ocr-insert'));
    await tester.scrollUntilVisible(
      insert,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<FilledButton>(insert).onPressed, isNull);
  });

  testWidgets('a photo without text is explained', (tester) async {
    await _openScreen(tester, _FakeRecognizer(text: ''));
    expect(find.byKey(const ValueKey('ocr-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('ocr-insert')), findsNothing);
  });

  testWidgets('a failure is shown and another photo can be picked', (
    tester,
  ) async {
    await _openScreen(
      tester,
      _FakeRecognizer(error: const OcrException('BAD_IMAGE')),
    );
    expect(find.byKey(const ValueKey('ocr-error')), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('ocr-gallery')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('cancelling the picker does not run recognition', (tester) async {
    final recognizer = _FakeRecognizer();
    await _openScreen(tester, recognizer, cancelPick: true);
    expect(recognizer.calls, 0);
    expect(find.byKey(const ValueKey('ocr-error')), findsNothing);
  });

  testWidgets('compose screen opens the OCR screen', (tester) async {
    final repository = DemoCommunityRepository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
      CampusApp(
        services: AppServices(
          repository: repository,
          correction: const UnavailableCorrectionService(),
          isDemo: true,
          textRecognizer: _FakeRecognizer(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'compose');
    await _tap(tester, 'ocr-open');
    expect(find.byType(OcrScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
