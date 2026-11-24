part of 'community_screen.dart';

class _CommunityPostDetail extends StatefulWidget {
  const _CommunityPostDetail({
    required this.service,
    required this.uid,
    required this.postId,
    required this.onDeleted,
  });

  final CommunityService service;
  final String uid;
  final String postId;
  final VoidCallback onDeleted;

  @override
  State<_CommunityPostDetail> createState() => _CommunityPostDetailState();
}

class _CommunityPostDetailState extends State<_CommunityPostDetail> {
  late Stream<CommunityPost?> _post = _watch();
  bool _deleted = false;

  Stream<CommunityPost?> _watch() =>
      widget.service.watchPost(widget.uid, widget.postId);

  void _markDeleted() {
    if (!mounted) return;
    widget.onDeleted();
    setState(() => _deleted = true);
  }

  @override
  Widget build(BuildContext context) => _CommunityScaffold(
    title: 'Community post',
    child: StreamBuilder<CommunityPost?>(
      stream: _post,
      builder: (context, snapshot) {
        if (_deleted) {
          return const _CommunityMessage(message: 'This post is unavailable.');
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading post'),
          );
        }
        final error = snapshot.error;
        final post = snapshot.data;
        if (error is FirebaseException && error.code == 'permission-denied' ||
            error == null && post == null) {
          return const _CommunityMessage(message: 'This post is unavailable.');
        }
        if (error != null) {
          return _CommunityMessage(
            message: _communityError(error, 'Could not load this post.'),
            action: TextButton(
              onPressed: () => setState(() => _post = _watch()),
              child: const Text('Retry'),
            ),
          );
        }
        return _CommunityDiscussion(
          post: post!,
          uid: widget.uid,
          service: widget.service,
          onDeleted: _markDeleted,
        );
      },
    ),
  );
}

class _CommunityDiscussion extends StatefulWidget {
  const _CommunityDiscussion({
    required this.post,
    required this.uid,
    required this.service,
    required this.onDeleted,
  });

  final CommunityPost post;
  final String uid;
  final CommunityService service;
  final VoidCallback onDeleted;

  @override
  State<_CommunityDiscussion> createState() => _CommunityDiscussionState();
}

class _CommunityDiscussionState extends State<_CommunityDiscussion> {
  final _form = GlobalKey<FormState>();
  final _body = TextEditingController();
  final _comments = <CommunityComment>[];
  final _removedComments = <String>{};
  CommunityCursor? _next;
  bool _loading = false;
  bool _mutating = false;
  String? _loadError;
  String? _writeError;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _loadComments({bool more = false}) async {
    if (more && (_loading || _next == null)) return;
    final request = ++_request;
    final cursor = more ? _next : null;
    setState(() {
      _loading = true;
      _loadError = null;
      if (!more) {
        _comments.clear();
        _next = null;
      }
    });
    try {
      final page = await widget.service.loadComments(
        widget.uid,
        widget.post.id,
        after: cursor,
      );
      if (!mounted || request != _request) return;
      final seen = {
        ..._removedComments,
        ..._comments.map((comment) => comment.id),
      };
      setState(() {
        _comments.addAll(
          page.comments.where((comment) => seen.add(comment.id)),
        );
        _next = page.next;
      });
    } catch (error) {
      if (mounted && request == _request) {
        setState(
          () => _loadError = _communityError(error, 'Could not load comments.'),
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _submitComment() async {
    if (_mutating || !_form.currentState!.validate()) return;
    final body = _body.text.trim();
    FocusScope.of(context).unfocus();
    await _write(() async {
      await widget.service.addComment(widget.uid, widget.post.id, body);
      if (!mounted) return;
      _body.clear();
      await _loadComments();
    }, 'Could not post your comment.');
  }

  Future<void> _confirmDelete({CommunityComment? comment}) async {
    if (_mutating) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(comment == null ? 'Delete post?' : 'Delete comment?'),
        content: Text(
          comment == null
              ? 'The post and its discussion will become unavailable.'
              : 'Your comment will be removed from this discussion.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _mutating) return;
    if (comment == null) {
      final onDeleted = widget.onDeleted;
      await _write(() async {
        await widget.service.deletePost(widget.uid, widget.post.id);
        // The post listener may close the discussion before the write returns.
        onDeleted();
      }, 'Could not delete your post.');
    } else {
      await _write(() async {
        await widget.service.deleteComment(
          widget.uid,
          widget.post.id,
          comment.id,
        );
        if (mounted) {
          setState(() {
            _removedComments.add(comment.id);
            _comments.removeWhere((item) => item.id == comment.id);
          });
        }
      }, 'Could not delete your comment.');
    }
  }

  Future<void> _report({CommunityComment? comment}) async {
    final service = widget.service;
    final uid = widget.uid;
    final postId = widget.post.id;
    final outcome = await showDialog<CommunityReportOutcome>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CommunityReportDialog(
        submit: (reason, note) => service.reportContent(
          uid,
          postId: postId,
          commentId: comment?.id,
          reason: reason,
          note: note,
        ),
        isComment: comment != null,
      ),
    );
    if (!mounted || outcome == null) return;
    final message = switch (outcome) {
      CommunityReportOutcome.submitted => 'Report submitted.',
      CommunityReportOutcome.alreadyReported =>
        'You already reported this content.',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _write(Future<void> Function() action, String fallback) async {
    setState(() {
      _mutating = true;
      _writeError = null;
    });
    try {
      await action();
    } catch (error) {
      if (mounted) {
        setState(() => _writeError = _communityError(error, fallback));
      }
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final date = localizations.formatMediumDate(post.createdAt.toLocal());
    return RefreshIndicator(
      onRefresh: _loadComments,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            post.title,
            style: theme.textTheme.headlineSmall?.copyWith(color: _heading),
          ),
          const SizedBox(height: 8),
          Text(
            '${post.category.label} · ${post.authorLabel(widget.uid)} · $date',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: _ContentMenu(
              label: 'Post options',
              enabled: !_mutating,
              isOwn: post.authorUid == widget.uid,
              onSelected: (isOwn) => isOwn ? _confirmDelete() : _report(),
            ),
          ),
          const SizedBox(height: 20),
          SelectableText(post.body),
          const SizedBox(height: 20),
          const Divider(),
          Text('Comments', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _body,
                  enabled: !_mutating,
                  minLines: 2,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Write a comment',
                    helperText: 'Up to 1,000 characters',
                    errorMaxLines: 3,
                    border: OutlineInputBorder(),
                  ),
                  validator: (text) => validateCommunityText(
                    text,
                    'Comment',
                    communityCommentLimit,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _mutating ? null : _submitComment,
                  child: const Text('Post comment'),
                ),
              ],
            ),
          ),
          if (_mutating)
            const LinearProgressIndicator(
              semanticsLabel: 'Updating discussion',
            ),
          if (_writeError case final error?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(liveRegion: true, child: Text(error)),
            ),
          const SizedBox(height: 12),
          for (final comment in _comments)
            Card(
              key: ValueKey(comment.id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${comment.authorLabel(widget.uid)} · '
                      '${localizations.formatMediumDate(comment.createdAt.toLocal())}',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    SelectableText(comment.body),
                    _ContentMenu(
                      label: 'Comment options',
                      enabled: !_mutating,
                      isOwn: comment.authorUid == widget.uid,
                      onSelected: (isOwn) => isOwn
                          ? _confirmDelete(comment: comment)
                          : _report(comment: comment),
                    ),
                  ],
                ),
              ),
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading comments',
                ),
              ),
            )
          else if (_loadError case final error?)
            _CommunityMessage(
              message: error,
              action: TextButton(
                onPressed: () => _loadComments(more: _next != null),
                child: const Text('Retry comments'),
              ),
            )
          else if (_comments.isEmpty && _next == null)
            const _CommunityMessage(message: 'No comments yet.')
          else if (_next != null)
            TextButton(
              onPressed: () => _loadComments(more: true),
              child: const Text('Load more comments'),
            ),
        ],
      ),
    );
  }
}

class _ContentMenu extends StatelessWidget {
  const _ContentMenu({
    required this.label,
    required this.enabled,
    required this.isOwn,
    required this.onSelected,
  });

  final String label;
  final bool enabled;
  final bool isOwn;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => PopupMenuButton<bool>(
    tooltip: label,
    enabled: enabled,
    onSelected: onSelected,
    itemBuilder: (_) => [
      PopupMenuItem(value: isOwn, child: Text(isOwn ? 'Delete' : 'Report')),
    ],
  );
}
