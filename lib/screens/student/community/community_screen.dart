import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'community_post.dart';
import 'community_service.dart';

part 'community_thread.dart';
part 'community_reporting.dart';

const _background = Color(0xFFF8FBF8);
const _heading = Color(0xFF173B27);

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({
    super.key,
    this.service = const FirestoreCommunityService(),
  });

  final CommunityService service;

  @override
  Widget build(BuildContext context) => _AccountGate(
    service: service,
    title: 'Community',
    builder: (uid) =>
        _CommunityFeed(key: ValueKey(uid), service: service, uid: uid),
  );
}

class _AccountGate extends StatefulWidget {
  const _AccountGate({
    required this.service,
    required this.title,
    required this.builder,
    this.expectedUid,
  });

  final CommunityService service;
  final String title;
  final Widget Function(String uid) builder;
  final String? expectedUid;

  @override
  State<_AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<_AccountGate> {
  late final _account = widget.service.watchAccount();

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
    stream: _account,
    builder: (context, snapshot) {
      final uid = snapshot.data;
      if (uid != null &&
          (widget.expectedUid == null || widget.expectedUid == uid)) {
        return widget.builder(uid);
      }
      return _CommunityScaffold(
        title: widget.title,
        child: snapshot.connectionState == ConnectionState.waiting
            ? const Center(child: CircularProgressIndicator())
            : const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Sign in with a student account to use Community.',
                  ),
                ),
              ),
      );
    },
  );
}

class _CommunityFeed extends StatefulWidget {
  const _CommunityFeed({super.key, required this.service, required this.uid});

  final CommunityService service;
  final String uid;

  @override
  State<_CommunityFeed> createState() => _CommunityFeedState();
}

class _CommunityFeedState extends State<_CommunityFeed> {
  CommunityCategory? _category;
  final _posts = <CommunityPost>[];
  final _removedPosts = <String>{};
  CommunityCursor? _next;
  bool _loading = false;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || _next == null)) return;
    final request = ++_request;
    final cursor = more ? _next : null;
    setState(() {
      _loading = true;
      _error = null;
      if (!more) {
        _posts.clear();
        _next = null;
      }
    });
    try {
      final page = await widget.service.loadPosts(
        widget.uid,
        category: _category,
        after: cursor,
      );
      if (!mounted || request != _request) return;
      final seen = {..._removedPosts, ..._posts.map((post) => post.id)};
      setState(() {
        _posts.addAll(page.posts.where((post) => seen.add(post.id)));
        _next = page.next;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(
          () => _error = _communityError(error, 'Could not load posts.'),
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _newPost() async {
    final service = widget.service;
    final account = widget.uid;
    final initialCategory = _category;
    final category = await Navigator.of(context).push<CommunityCategory>(
      MaterialPageRoute(
        builder: (_) => _AccountGate(
          service: service,
          expectedUid: account,
          title: 'New post',
          builder: (uid) => _CommunityComposer(
            service: service,
            uid: uid,
            initialCategory: initialCategory,
          ),
        ),
      ),
    );
    if (!mounted || category == null) return;
    if (_category != null) _category = category;
    await _load();
  }

  void _openPost(String postId) {
    final service = widget.service;
    final account = widget.uid;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AccountGate(
          service: service,
          expectedUid: account,
          title: 'Community post',
          builder: (uid) => _CommunityPostDetail(
            service: service,
            uid: uid,
            postId: postId,
            onDeleted: () {
              if (!mounted) return;
              setState(() {
                _removedPosts.add(postId);
                _posts.removeWhere((post) => post.id == postId);
              });
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _CommunityScaffold(
    title: 'Community',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<CommunityCategory?>(
                key: ValueKey(_category),
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('All categories'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('All categories'),
                  ),
                  for (final category in CommunityCategory.values)
                    DropdownMenuItem(
                      value: category,
                      child: Text(category.label),
                    ),
                ],
                onChanged: (category) {
                  if (_category == category) return;
                  _category = category;
                  _load();
                },
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _newPost,
                icon: const Icon(Icons.add),
                label: const Text('New post'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              children: [
                for (final post in _posts)
                  Card(
                    child: ListTile(
                      title: Text(
                        post.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${post.category.label} · ${post.authorLabel(widget.uid)}',
                      ),
                      onTap: () => _openPost(post.id),
                    ),
                  ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading posts',
                      ),
                    ),
                  )
                else if (_error case final error?)
                  _CommunityMessage(
                    message: error,
                    action: TextButton(
                      onPressed: () => _load(more: _next != null),
                      child: const Text('Retry'),
                    ),
                  )
                else if (_posts.isEmpty && _next == null)
                  _CommunityMessage(
                    message: _category == null
                        ? 'No posts yet.'
                        : 'No posts in this category yet.',
                  ),
                if (!_loading && _error == null && _next != null)
                  TextButton(
                    onPressed: () => _load(more: true),
                    child: const Text('Load more'),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _CommunityComposer extends StatefulWidget {
  const _CommunityComposer({
    required this.service,
    required this.uid,
    this.initialCategory,
  });

  final CommunityService service;
  final String uid;
  final CommunityCategory? initialCategory;

  @override
  State<_CommunityComposer> createState() => _CommunityComposerState();
}

class _CommunityComposerState extends State<_CommunityComposer> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  late CommunityCategory _category =
      widget.initialCategory ?? CommunityCategory.general;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final invalidFields = _form.currentState!.validateGranularly();
    if (invalidFields.isNotEmpty) {
      await Scrollable.ensureVisible(invalidFields.first.context);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.service.createPost(
        widget.uid,
        category: _category,
        title: _title.text.trim(),
        body: _body.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(_category);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = _communityError(error, 'Could not publish your post.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => _CommunityScaffold(
    title: 'New post',
    child: Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Other students can read your post. Leave out contact details and sensitive information.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<CommunityCategory>(
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final category in CommunityCategory.values)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category.label),
                  ),
              ],
              onChanged: _saving ? null : (category) => _category = category!,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Title',
                helperText: 'Up to 120 characters',
                errorMaxLines: 3,
                border: OutlineInputBorder(),
              ),
              validator: (text) =>
                  validateCommunityText(text, 'Title', communityTitleLimit),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _body,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Body',
                helperText: 'Up to 2,000 characters',
                errorMaxLines: 3,
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (text) =>
                  validateCommunityText(text, 'Body', communityBodyLimit),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Publishing…' : 'Publish post'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CommunityScaffold extends StatelessWidget {
  const _CommunityScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    appBar: AppBar(title: Text(title), foregroundColor: _heading),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 528),
          child: child,
        ),
      ),
    ),
  );
}

class _CommunityMessage extends StatelessWidget {
  const _CommunityMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        ?action,
      ],
    ),
  );
}

String _communityError(Object error, String fallback) {
  if (error is CommunitySessionChanged) {
    return 'Your session changed. Reopen Community after signing in.';
  }
  if (error is! FirebaseException) return fallback;
  return switch (error.code) {
    'permission-denied' =>
      '$fallback Community is available to student accounts.',
    'unavailable' ||
    'deadline-exceeded' => '$fallback Check your connection and try again.',
    _ => fallback,
  };
}
