import 'package:campus_mini_feed/app.dart';
import 'package:campus_mini_feed/core/bootstrap.dart';
import 'package:campus_mini_feed/core/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const phase = String.fromEnvironment('MP3_PHASE');
  const title = 'MP3 상호작용 확인';
  const commentA = '기기 A에서 작성한 시험 댓글입니다.';
  const commentB = '기기 B에서도 같은 댓글을 확인했습니다.';
  testWidgets('MP3 real Android Firebase interaction phase $phase', (
    tester,
  ) async {
    final services = await bootstrap();
    expect(services.isDemo, isFalse);
    final repo = services.repository;
    addTearDown(repo.dispose);
    if (phase == 'a') {
      await repo.createPost(
        boardId: 'free',
        title: title,
        content: '두 기기의 공감과 댓글 동기화를 확인하는 가상 게시글입니다.',
      );
    }
    final posts = await repo
        .watchPosts()
        .firstWhere((items) => items.any((p) => p.title == title && !p.pending))
        .timeout(const Duration(seconds: 30));
    final post = posts.singleWhere((p) => p.title == title);
    if (phase == 'b') expect(repo.userId, isNot(post.authorId));
    if (phase == 'a2') expect(repo.userId, post.authorId);
    Future<Set<String>> likes(int count) => repo
        .watchLikes(post.id)
        .firstWhere((items) => items.length == count)
        .timeout(const Duration(seconds: 30));
    Future<List<FeedComment>> comments(int count) => repo
        .watchComments(post.id)
        .firstWhere((items) => items.length == count)
        .timeout(const Duration(seconds: 30));
    Future<void> visible(Finder finder) async {
      for (var i = 0; i < 160 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name) async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await binding.takeScreenshot(name);
    }

    Future<void> like(int count) async {
      await tester.tap(find.byKey(const ValueKey('like')));
      await likes(count);
      await tester.pumpAndSettle();
    }

    Future<void> comment(String text, int count) async {
      await tester.enterText(
        find.byKey(const ValueKey('comment-content')),
        text,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('send-comment')));
      await comments(count);
      await visible(find.text(text));
    }

    await tester.pumpWidget(CampusApp(services: services));
    await visible(find.text(title));
    await tester.tap(find.text(title));
    await visible(find.byKey(const ValueKey('like')));
    await binding.convertFlutterSurfaceToImage();
    await tester.pumpAndSettle();
    if (phase == 'a') {
      await likes(0);
      await like(1);
      expect((await likes(1)).contains(repo.userId), isTrue);
      await comment(commentA, 1);
      await capture('01_a_like_comment');
      await tester.tap(find.byKey(const ValueKey('report')));
      await visible(find.text('신고하기'));
      await tester.tap(find.text('신고하기'));
      await visible(find.text('기타'));
      await tester.tap(find.text('기타'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byWidgetPredicate(
          (widget) =>
              widget is TextField &&
              widget.decoration?.hintText == '자세한 내용을 적어 주세요(선택)',
        ),
        '신고 저장 확인을 위한 가상 시험 사유입니다.',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await capture('04_report_reason');
      await tester.ensureVisible(find.widgetWithText(FilledButton, '신고하기'));
      await tester.tap(find.widgetWithText(FilledButton, '신고하기'));
      await visible(find.text('신고가 접수됐어요'));
      await capture('05_report_received');
    } else if (phase == 'b') {
      expect((await likes(1)).contains(repo.userId), isFalse);
      expect((await comments(1)).single.content, commentA);
      await visible(find.text(commentA));
      await capture('02_b_received_a');
      await like(2);
      await like(1);
      await like(2);
      expect((await likes(2)).contains(repo.userId), isTrue);
      await comment(commentB, 2);
      await capture('03_b_like_comment');
    } else if (phase == 'a2') {
      final current = await likes(2);
      expect(current.contains(repo.userId), isTrue);
      final synced = await comments(2);
      expect(synced.map((c) => c.content), containsAll([commentA, commentB]));
      await visible(find.text(commentB));
      await capture('06_a_received_b');
      await like(1);
      expect((await likes(1)).contains(repo.userId), isFalse);
      await capture('07_a_like_canceled');
    } else {
      fail('Unknown MP3 phase');
    }
    binding.reportData = {
      ...?binding.reportData,
      'phase': phase,
      'postId': post.id,
      'userId': repo.userId,
      'authorId': post.authorId,
      'passed': true,
    };
  });
}
