import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'community_post.dart';

abstract interface class CommunityCursor {}

typedef CommunityPage = ({List<CommunityPost> posts, CommunityCursor? next});
typedef CommunityCommentPage = ({
  List<CommunityComment> comments,
  CommunityCursor? next,
});

enum CommunityReportOutcome { submitted, alreadyReported }

abstract interface class CommunityService {
  Stream<String?> watchAccount();

  Future<CommunityPage> loadPosts(
    String uid, {
    CommunityCategory? category,
    CommunityCursor? after,
  });

  Stream<CommunityPost?> watchPost(String uid, String postId);

  Future<CommunityCommentPage> loadComments(
    String uid,
    String postId, {
    CommunityCursor? after,
  });

  Future<void> addComment(String uid, String postId, String body);

  Future<void> deletePost(String uid, String postId);

  Future<void> deleteComment(String uid, String postId, String commentId);

  Future<CommunityReportOutcome> reportContent(
    String uid, {
    required String postId,
    String? commentId,
    required CommunityReportReason reason,
    String? note,
  });

  Future<void> createPost(
    String uid, {
    required CommunityCategory category,
    required String title,
    required String body,
  });
}

class FirestoreCommunityService implements CommunityService {
  const FirestoreCommunityService();

  static const _pageSize = 20;
  static const _server = GetOptions(source: Source.server);

  CollectionReference<Map<String, dynamic>> get _posts =>
      FirebaseFirestore.instance.collection('communityPosts');

  @override
  Stream<String?> watchAccount() => FirebaseAuth.instance
      .authStateChanges()
      .map((user) => user?.uid)
      .distinct();

  void _requireAccount(String uid) {
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw const CommunitySessionChanged();
    }
  }

  @override
  Future<CommunityPage> loadPosts(
    String uid, {
    CommunityCategory? category,
    CommunityCursor? after,
  }) async {
    _requireAccount(uid);
    var query = _posts.where('state', isEqualTo: 'visible');
    if (category != null) {
      query = query.where('category', isEqualTo: category.id);
    }
    final page = await _loadVisiblePage(uid, query, after);
    return (
      posts: page.docs.map(_decode).nonNulls.toList(growable: false),
      next: page.next,
    );
  }

  @override
  Stream<CommunityPost?> watchPost(String uid, String postId) async* {
    _requireAccount(uid);
    await for (final snapshot
        in _posts.doc(postId).snapshots(includeMetadataChanges: true)) {
      _requireAccount(uid);
      if (!snapshot.metadata.isFromCache &&
          !snapshot.metadata.hasPendingWrites) {
        yield _decode(snapshot);
      }
    }
  }

  CollectionReference<Map<String, dynamic>> _comments(String postId) =>
      _posts.doc(postId).collection('communityComments');

  @override
  Future<CommunityCommentPage> loadComments(
    String uid,
    String postId, {
    CommunityCursor? after,
  }) async {
    final page = await _loadVisiblePage(
      uid,
      _comments(postId).where('state', isEqualTo: 'visible'),
      after,
    );
    return (
      comments: page.docs.map(_decodeComment).nonNulls.toList(growable: false),
      next: page.next,
    );
  }

  Future<
    ({
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      CommunityCursor? next,
    })
  >
  _loadVisiblePage(
    String uid,
    Query<Map<String, dynamic>> query,
    CommunityCursor? after,
  ) async {
    _requireAccount(uid);
    query = query.orderBy('createdAt', descending: true).limit(_pageSize);
    if (after case final _FirestoreCommunityCursor cursor) {
      query = query.startAfterDocument(cursor.document);
    }
    final result = await query.get(_server);
    _requireAccount(uid);
    final confirmed = result.docs
        .where((doc) => !doc.metadata.hasPendingWrites)
        .toList(growable: false);
    return (
      docs: confirmed,
      next: result.docs.length == _pageSize && confirmed.isNotEmpty
          ? _FirestoreCommunityCursor(confirmed.last)
          : null,
    );
  }

  @override
  Future<void> addComment(String uid, String postId, String body) async {
    _requireAccount(uid);
    if (validateCommunityText(body, 'Comment', communityCommentLimit) != null) {
      throw ArgumentError('Invalid community comment text.');
    }
    await _comments(postId).doc().set({
      'authorUid': uid,
      'body': body.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'state': 'visible',
    });
    _requireAccount(uid);
  }

  @override
  Future<void> deletePost(String uid, String postId) =>
      _deleteContent(uid, _posts.doc(postId), ['title', 'body']);

  @override
  Future<void> deleteComment(String uid, String postId, String commentId) =>
      _deleteContent(uid, _comments(postId).doc(commentId), ['body']);

  Future<void> _deleteContent(
    String uid,
    DocumentReference<Map<String, dynamic>> reference,
    List<String> fields,
  ) async {
    _requireAccount(uid);
    await reference.update({
      'state': 'deleted',
      for (final field in fields) field: FieldValue.delete(),
    });
    _requireAccount(uid);
  }

  @override
  Future<CommunityReportOutcome> reportContent(
    String uid, {
    required String postId,
    String? commentId,
    required CommunityReportReason reason,
    String? note,
  }) async {
    _requireAccount(uid);
    final trimmed = note?.trim() ?? '';
    if (trimmed.runes.length > communityReportNoteLimit) {
      throw ArgumentError('Invalid community report note.');
    }
    // Post and comment IDs are fixed-width alphanumeric Firestore auto IDs.
    final targetKey = commentId == null
        ? 'p_$postId'
        : 'c_${postId}_$commentId';
    final db = FirebaseFirestore.instance;
    final report = db.collection('communityReports').doc('${targetKey}_$uid');
    final receipt = db
        .collection('communityReportReceipts')
        .doc(uid)
        .collection('targets')
        .doc(targetKey);
    final outcome = await db.runTransaction((transaction) async {
      _requireAccount(uid);
      final existing = await transaction.get(receipt);
      _requireAccount(uid);
      if (existing.exists) return CommunityReportOutcome.alreadyReported;
      transaction.set(report, {
        'reporterUid': uid,
        'targetType': commentId == null ? 'post' : 'comment',
        'postId': postId,
        'commentId': ?commentId,
        'reason': reason.id,
        if (trimmed.isNotEmpty) 'note': trimmed,
        'createdAt': FieldValue.serverTimestamp(),
        'reviewState': 'pending',
      });
      transaction.set(receipt, {'createdAt': FieldValue.serverTimestamp()});
      return CommunityReportOutcome.submitted;
    });
    _requireAccount(uid);
    return outcome;
  }

  static CommunityComment? _decodeComment(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final author = data['authorUid'];
    final body = data['body'];
    final timestamp = data['createdAt'];
    if (data['state'] != 'visible' ||
        author is! String ||
        body is! String ||
        timestamp is! Timestamp) {
      return null;
    }
    return CommunityComment(
      id: doc.id,
      authorUid: author,
      body: body,
      createdAt: timestamp.toDate(),
    );
  }

  @override
  Future<void> createPost(
    String uid, {
    required CommunityCategory category,
    required String title,
    required String body,
  }) async {
    _requireAccount(uid);
    if (validateCommunityText(title, 'Title', communityTitleLimit) != null ||
        validateCommunityText(body, 'Body', communityBodyLimit) != null) {
      throw ArgumentError('Invalid community post text.');
    }
    await _posts.doc().set({
      'authorUid': uid,
      'category': category.id,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'state': 'visible',
    });
    _requireAccount(uid);
  }

  static CommunityPost? _decode(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null || data['state'] != 'visible') return null;
    final category = CommunityCategory.values
        .where((category) => category.id == data['category'])
        .firstOrNull;
    final author = data['authorUid'];
    final title = data['title'];
    final body = data['body'];
    final timestamp = data['createdAt'];
    if (category == null ||
        author is! String ||
        title is! String ||
        body is! String ||
        timestamp is! Timestamp) {
      return null;
    }
    return CommunityPost(
      id: doc.id,
      authorUid: author,
      category: category,
      title: title,
      body: body,
      createdAt: timestamp.toDate(),
    );
  }
}

class _FirestoreCommunityCursor implements CommunityCursor {
  const _FirestoreCommunityCursor(this.document);

  final DocumentSnapshot<Map<String, dynamic>> document;
}

class CommunitySessionChanged implements Exception {
  const CommunitySessionChanged();
}
