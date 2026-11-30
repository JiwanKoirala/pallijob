import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/screens/dashboard/desktop_dashboard_frame.dart';
import 'package:pallijob/screens/student/community/community_post.dart';
import 'package:pallijob/screens/student/community/community_screen.dart';
import 'package:pallijob/screens/student/community/community_service.dart';
import 'package:pallijob/screens/student/student_dashboard_screen.dart';

void main() {
  testWidgets('Community opens from Home and keeps four navigation tabs', (
    tester,
  ) async {
    final service = _FakeCommunityService();
    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          latestJobsStream: Stream.value(const []),
          communityService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    await tester.tap(find.byTooltip('Community'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Community'), findsOneWidget);
    expect(find.text('No posts yet.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Search Jobs'), findsOneWidget);
    expect(find.text('Learn & Prepare'), findsOneWidget);
    expect(find.byTooltip('My Profile'), findsOneWidget);
  });

  testWidgets('desktop Community shortcut opens the existing feed', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          latestJobsStream: Stream.value(const []),
          communityService: _FakeCommunityService(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Community'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(DashboardShortcut, 'Community'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Community'), findsOneWidget);
    expect(find.text('No posts yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pagination, filtering and detail use the matching request', (
    tester,
  ) async {
    final cursor = _Cursor();
    final latest = _post(
      'latest',
      CommunityCategory.general,
      author: 'student-a',
    );
    final older = _post('older', CommunityCategory.koreanLife);
    final service = _FakeCommunityService()
      ..onList = (_, category, after) async {
        if (category != null) return (posts: [older], next: null);
        if (after == cursor) return (posts: [older], next: null);
        return (posts: [latest], next: cursor);
      }
      ..onDetail = (_, id) async => id == older.id ? older : null;
    await _open(tester, service);

    expect(find.text('You'), findsOneWidget);
    await _tap(tester, 'Load more');
    expect(service.requests.last.after, same(cursor));
    expect(find.text('Student'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<CommunityCategory?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Korean Life').last);
    await tester.pumpAndSettle();
    expect(service.requests.last.category, CommunityCategory.koreanLife);
    expect(service.requests.last.after, isNull);
    expect(find.text('latest'), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<CommunityCategory?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All categories').last);
    await tester.pumpAndSettle();
    expect(service.requests.last.category, isNull);
    expect(find.text('latest'), findsOneWidget);
    await _tap(tester, 'Load more');
    await _tap(tester, 'older');
    expect(service.detailId, older.id);
    expect(find.text(older.body), findsOneWidget);
    expect(find.textContaining('student-b'), findsNothing);
  });

  testWidgets('the Ocean Blue feed shows loading then the empty state', (
    tester,
  ) async {
    final pending = Completer<CommunityPage>();
    final service = _FakeCommunityService()
      ..onList = (_, _, _) => pending.future;
    await tester.pumpWidget(
      MaterialApp(
        theme: OceanBlue.lightTheme(),
        home: CommunityScreen(service: service),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('Loading posts'), findsOneWidget);
    expect(find.text('No posts yet.'), findsNothing);
    pending.complete((posts: const <CommunityPost>[], next: null));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading posts'), findsNothing);
    expect(find.text('No posts yet.'), findsOneWidget);
    expect(find.text('New post').hitTestable(), findsOneWidget);
  });

  testWidgets('feed retry and a removed post use safe error states', (
    tester,
  ) async {
    final service = _FakeCommunityService()
      ..onList = (_, _, _) async => throw FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
    await _open(tester, service);
    expect(find.textContaining('Check your connection'), findsOneWidget);
    service.onList = (_, _, _) async =>
        (posts: [_post('Hidden later', CommunityCategory.general)], next: null);
    service.onDetail = (_, _) async => throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
    await _tap(tester, 'Retry');
    await _tap(tester, 'Hidden later');
    expect(find.text('This post is unavailable.'), findsOneWidget);
    expect(find.text('Body of Hidden later'), findsNothing);
  });

  testWidgets('publishes trimmed text after validation on a small screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _FakeCommunityService();
    await _open(tester, service, scaler: const TextScaler.linear(2));
    await _tap(tester, 'New post');
    await _tap(tester, 'Publish post');
    expect(find.text('Enter a title.'), findsOneWidget);
    expect(find.text('Enter a body.'), findsOneWidget);

    final title = find.widgetWithText(TextFormField, 'Title');
    final body = find.widgetWithText(TextFormField, 'Body');
    await tester.ensureVisible(title);
    await tester.enterText(title, 'A' * 121);
    await tester.ensureVisible(body);
    await tester.enterText(body, '한' * 2001);
    await _tap(tester, 'Publish post');
    expect(find.text('Title must be 120 characters or fewer.'), findsOneWidget);
    expect(find.text('Body must be 2000 characters or fewer.'), findsOneWidget);
    expect(service.created, isNull);

    await tester.ensureVisible(title);
    await tester.enterText(title, '  First post  ');
    await tester.ensureVisible(body);
    await tester.enterText(body, '  Hello everyone.  ');
    await _tap(tester, 'Publish post');
    expect(service.created?.title, 'First post');
    expect(service.created?.body, 'Hello everyone.');
    expect(service.created?.category, CommunityCategory.general);
    expect(find.text('First post'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'comments paginate, retry and refresh independently of the feed',
    (tester) async {
      final post = _post('Discussion', CommunityCategory.general);
      final newer = _comment('Newer comment', author: 'student-a');
      final older = _comment('Older comment');
      final cursor = _Cursor();
      final service = _FakeCommunityService()
        ..onList = (_, _, _) async {
          return (posts: [post], next: null);
        }
        ..onDetail = (_, _) async {
          return post;
        }
        ..onComments = (_) async => throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'unavailable',
        );
      await _open(tester, service);
      await _tap(tester, post.title);
      expect(find.textContaining('Could not load comments'), findsOneWidget);
      service.onComments = (after) async => after == cursor
          ? (comments: [older], next: null)
          : (comments: [newer], next: cursor);
      await _tap(tester, 'Retry comments');
      expect(find.text(newer.body), findsOneWidget);
      await _tap(tester, 'Load more comments');
      expect(service.commentRequests.last, same(cursor));
      expect(find.text(older.body), findsOneWidget);
      expect(find.textContaining('student-b'), findsNothing);
      expect(find.byTooltip('Post options'), findsOneWidget);
      expect(find.byTooltip('Comment options'), findsNWidgets(2));
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(service.commentRequests.last, isNull);
      expect(find.text(older.body), findsNothing);
      expect(find.text(newer.body), findsOneWidget);
    },
  );

  testWidgets('comment composer validates and prevents duplicate submission', (
    tester,
  ) async {
    final post = _post('Discussion', CommunityCategory.general);
    final pending = Completer<void>();
    final service = _FakeCommunityService()
      ..onList = (_, _, _) async {
        return (posts: [post], next: null);
      }
      ..onDetail = (_, _) async {
        return post;
      }
      ..onComment = () => pending.future;
    await _open(tester, service);
    await _tap(tester, post.title);
    expect(find.text('No comments yet.'), findsOneWidget);
    await _tap(tester, 'Post comment');
    expect(find.text('Enter a comment.'), findsOneWidget);
    final field = find.widgetWithText(TextFormField, 'Write a comment');
    await tester.enterText(field, '한' * 1001);
    await _tap(tester, 'Post comment');
    expect(
      find.text('Comment must be 1000 characters or fewer.'),
      findsOneWidget,
    );
    expect(service.sentComments, isEmpty);

    await tester.enterText(field, '  A new comment.  ');
    final submit = find.widgetWithText(FilledButton, 'Post comment');
    await tester.pumpAndSettle();
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(service.sentComments, ['A new comment.']);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('A new comment.'), findsOneWidget);
    expect(service.sentComments, hasLength(1));
  });

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'author deletion fits ${size.width}×${size.height} at 2× text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final post = _post(
          'My discussion',
          CommunityCategory.general,
          author: 'student-a',
        );
        final own = _comment('My own response', author: 'student-a');
        final other = _comment('Another response');
        final service = _FakeCommunityService()
          ..onList = (_, _, _) async {
            return (posts: [post], next: null);
          }
          ..onDetail = (_, _) async {
            return post;
          }
          ..comments.addAll([own, other]);
        await _open(tester, service, scaler: const TextScaler.linear(2));
        await _tap(tester, post.title);
        await _tapThreadMenu(tester, 'Post options');
        expect(find.text('Delete post?'), findsOneWidget);
        await _tap(tester, 'Cancel');
        expect(service.deletedPostIds, isEmpty);

        await _tapThreadMenu(tester, 'Comment options', commentId: own.id);
        expect(find.text('Delete comment?'), findsOneWidget);
        await _tap(tester, 'Delete');
        expect(service.deletedCommentIds, [own.id]);
        expect(find.text(own.body), findsNothing);
        expect(find.text(other.body), findsOneWidget);
        expect(find.byTooltip('Comment options'), findsOneWidget);
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await _tapThreadMenu(tester, 'Post options');
        await _tap(tester, 'Delete');
        expect(service.deletedPostIds, [post.id]);
        expect(find.text('This post is unavailable.'), findsOneWidget);
        expect(find.text(post.body), findsNothing);
        expect(find.text('Post comment'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text(post.title), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'long titles and keyboard-open comments fit at ${size.width} with 2x text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.view.resetPadding);
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
        const title =
            'Advice for international students preparing for their first weekend shift in Korea';
        final post = _post(title, CommunityCategory.visaWorkQuestions);
        final service = _FakeCommunityService();
        service.onList = (_, _, _) async => (posts: [post], next: null);
        service.onDetail = (_, _) async => post;
        await _open(tester, service, scaler: const TextScaler.linear(2));
        final headline = find.text(title);
        expect(tester.widget<Text>(headline).maxLines, 3);
        await _tap(tester, title);
        expect(tester.widget<Text>(headline).maxLines, isNull);

        final commentField = find.widgetWithText(
          TextFormField,
          'Write a comment',
        );
        await tester.scrollUntilVisible(
          commentField,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(commentField, 'Thanks for sharing.');
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        expect(commentField.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _tap(tester, 'Post comment');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(service.sentComments, ['Thanks for sharing.']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (size, reportComment) in [
    (const Size(390, 844), false),
    (const Size(320, 568), true),
  ]) {
    testWidgets(
      'private reporting fits ${size.width}×${size.height} at 2× text',
      (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final post = _post('Reported discussion', CommunityCategory.general);
        final comment = _comment('Reported reply');
        final service = _FakeCommunityService();
        service.onList = (_, _, _) async => (posts: [post], next: null);
        service.onDetail = (_, _) async => post;
        service.comments.add(comment);
        await _open(tester, service, scaler: const TextScaler.linear(2));
        await _tap(tester, post.title);

        final options = reportComment ? 'Comment options' : 'Post options';
        await _tapThreadMenu(
          tester,
          options,
          action: 'Report',
          commentId: reportComment ? comment.id : null,
        );
        expect(
          find.text(reportComment ? 'Report comment' : 'Report post'),
          findsOneWidget,
        );
        expect(find.text('Delete'), findsNothing);
        await _tap(tester, 'Submit report');
        expect(find.text('Choose a reason.'), findsOneWidget);
        await _chooseReportReason(tester, 'Scam');
        final note = find.widgetWithText(TextFormField, 'Note (optional)');
        await tester.ensureVisible(note);
        await tester.pumpAndSettle();
        await tester.enterText(note, '한' * 301);
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        expect(tester.takeException(), isNull);
        await _tap(tester, 'Submit report');
        expect(
          find.text('Note must be 300 characters or fewer.'),
          findsOneWidget,
        );
        expect(service.reports, isEmpty);
        await tester.ensureVisible(note);
        await tester.pumpAndSettle();
        await tester.enterText(note, '  Example note  ');
        await _tap(tester, 'Submit report');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.text('Report submitted.'), findsOneWidget);
        expect(service.reports.single, (
          postId: post.id,
          commentId: reportComment ? comment.id : null,
          reason: CommunityReportReason.scam,
          note: 'Example note',
        ));
        expect(find.text('This post is unavailable.'), findsNothing);
        expect(tester.takeException(), isNull);

        final context = tester.element(find.text('Report submitted.'));
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        await _tapThreadMenu(
          tester,
          options,
          action: 'Report',
          commentId: reportComment ? comment.id : null,
        );
        await _chooseReportReason(tester, 'Spam');
        await _tap(tester, 'Submit report');
        expect(find.text('You already reported this content.'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'report failure retains the form and prevents a duplicate in-flight submission',
    (tester) async {
      final post = _post('Discussion to report', CommunityCategory.general);
      final request = Completer<CommunityReportOutcome>();
      final service = _FakeCommunityService();
      service.onList = (_, _, _) async => (posts: [post], next: null);
      service.onDetail = (_, _) async => post;
      service.onReport = () => request.future;
      await _open(tester, service);
      await _tap(tester, post.title);
      await _tapThreadMenu(tester, 'Post options', action: 'Report');
      await _chooseReportReason(tester, 'Harassment');
      await tester.tap(find.text('Submit report'));
      await tester.pump();
      final submitting = find.widgetWithText(FilledButton, 'Submitting…');
      expect(tester.widget<FilledButton>(submitting).onPressed, isNull);
      expect(service.reports, hasLength(1));
      request.completeError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('This content may be unavailable'),
        findsOneWidget,
      );
      expect(find.text('Report post'), findsOneWidget);
      expect(find.text('Harassment'), findsOneWidget);
      service.onReport = () async => CommunityReportOutcome.submitted;
      await _tap(tester, 'Submit report');
      expect(find.text('Report submitted.'), findsOneWidget);
    },
  );

  testWidgets('an open thread closes when the server revokes post access', (
    tester,
  ) async {
    final changes = StreamController<CommunityPost?>();
    addTearDown(changes.close);
    final post = _post(
      'Another student’s discussion',
      CommunityCategory.general,
    );
    final service = _FakeCommunityService()
      ..onList = (_, _, _) async {
        return (posts: [post], next: null);
      }
      ..onDetail = (_, _) async {
        return post;
      }
      ..postChanges = changes.stream
      ..comments.add(_comment('A response'));
    await _open(tester, service);
    await _tap(tester, post.title);
    expect(find.text(post.body), findsOneWidget);
    expect(find.text('A response'), findsOneWidget);
    changes.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await tester.pumpAndSettle();
    expect(find.text('This post is unavailable.'), findsOneWidget);
    expect(find.text(post.body), findsNothing);
    expect(find.text('A response'), findsNothing);
    expect(find.text('Post comment'), findsNothing);
  });

  testWidgets('an account change clears the previous post detail and feed', (
    tester,
  ) async {
    final accounts = StreamController<String?>.broadcast();
    addTearDown(accounts.close);
    final post = _post('Old session post', CommunityCategory.general);
    final service = _FakeCommunityService(accounts: accounts.stream)
      ..onList = (uid, _, _) async {
        return (posts: [if (uid == 'student-a') post], next: null);
      }
      ..onDetail = (_, _) async => post;
    await _open(tester, service);
    await _tap(tester, post.title);
    expect(find.text(post.body), findsOneWidget);
    accounts.add('student-b');
    await tester.pumpAndSettle();
    expect(find.text(post.body), findsNothing);
    expect(
      find.textContaining('Sign in with a student account'),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(post.title), findsNothing);
    expect(find.text('No posts yet.'), findsOneWidget);
  });
}

CommunityPost _post(
  String title,
  CommunityCategory category, {
  String author = 'student-b',
}) => CommunityPost(
  id: title,
  authorUid: author,
  category: category,
  title: title,
  body: 'Body of $title',
  createdAt: DateTime(2026, 1, 1),
);

CommunityComment _comment(String body, {String author = 'student-b'}) =>
    CommunityComment(
      id: body,
      authorUid: author,
      body: body,
      createdAt: DateTime(2026, 1, 1),
    );

Future<void> _tapThreadMenu(
  WidgetTester tester,
  String tooltip, {
  String action = 'Delete',
  String? commentId,
}) async {
  final menu = find.byTooltip(tooltip);
  final trigger = commentId == null
      ? menu
      : find.descendant(of: find.byKey(ValueKey(commentId)), matching: menu);
  await tester.scrollUntilVisible(
    trigger,
    140,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(trigger);
  await tester.pumpAndSettle();
  expect(find.text(action == 'Delete' ? 'Report' : 'Delete'), findsNothing);
  await _tap(tester, action);
}

Future<void> _chooseReportReason(WidgetTester tester, String reason) async {
  final dropdown = find.byType(DropdownButtonFormField<CommunityReportReason>);
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(reason).last);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  CommunityService service, {
  TextScaler scaler = TextScaler.noScaling,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: OceanBlue.lightTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: scaler),
        child: child!,
      ),
      home: CommunityScreen(service: service),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

class _Cursor implements CommunityCursor {}

class _FakeCommunityService implements CommunityService {
  _FakeCommunityService({this.accounts});

  final Stream<String?>? accounts;
  final requests = <({CommunityCategory? category, CommunityCursor? after})>[];
  Future<CommunityPage> Function(String, CommunityCategory?, CommunityCursor?)?
  onList;
  Future<CommunityPost?> Function(String, String)? onDetail;
  Stream<CommunityPost?>? postChanges;
  Future<CommunityCommentPage> Function(CommunityCursor?)? onComments;
  Future<void> Function()? onComment;
  final comments = <CommunityComment>[];
  final commentRequests = <CommunityCursor?>[];
  final sentComments = <String>[];
  final deletedPostIds = <String>[];
  final deletedCommentIds = <String>[];
  Future<CommunityReportOutcome> Function()? onReport;
  final reports =
      <
        ({
          String postId,
          String? commentId,
          CommunityReportReason reason,
          String? note,
        })
      >[];
  CommunityPost? created;
  String? detailId;

  @override
  Stream<String?> watchAccount() async* {
    yield 'student-a';
    if (accounts case final stream?) yield* stream;
  }

  @override
  Future<CommunityPage> loadPosts(
    String uid, {
    CommunityCategory? category,
    CommunityCursor? after,
  }) async {
    requests.add((category: category, after: after));
    if (onList case final load?) return load(uid, category, after);
    return (posts: [?created], next: null);
  }

  @override
  Stream<CommunityPost?> watchPost(String uid, String postId) async* {
    detailId = postId;
    yield await onDetail?.call(uid, postId);
    if (postChanges case final changes?) yield* changes;
  }

  @override
  Future<CommunityCommentPage> loadComments(
    String uid,
    String postId, {
    CommunityCursor? after,
  }) async {
    commentRequests.add(after);
    if (onComments case final load?) return load(after);
    return (comments: List.of(comments), next: null);
  }

  @override
  Future<void> addComment(String uid, String postId, String body) async {
    sentComments.add(body);
    await onComment?.call();
    comments.insert(0, _comment(body, author: uid));
  }

  @override
  Future<void> deletePost(String uid, String postId) async {
    deletedPostIds.add(postId);
  }

  @override
  Future<void> deleteComment(
    String uid,
    String postId,
    String commentId,
  ) async {
    deletedCommentIds.add(commentId);
    comments.removeWhere((comment) => comment.id == commentId);
  }

  @override
  Future<CommunityReportOutcome> reportContent(
    String uid, {
    required String postId,
    String? commentId,
    required CommunityReportReason reason,
    String? note,
  }) async {
    final duplicate = reports.any(
      (report) => report.postId == postId && report.commentId == commentId,
    );
    reports.add((
      postId: postId,
      commentId: commentId,
      reason: reason,
      note: note,
    ));
    if (onReport case final submit?) return submit();
    return duplicate
        ? CommunityReportOutcome.alreadyReported
        : CommunityReportOutcome.submitted;
  }

  @override
  Future<void> createPost(
    String uid, {
    required CommunityCategory category,
    required String title,
    required String body,
  }) async {
    created = CommunityPost(
      id: 'created',
      authorUid: uid,
      category: category,
      title: title,
      body: body,
      createdAt: DateTime(2026, 1, 1),
    );
  }
}
