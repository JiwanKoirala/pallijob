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
        scrollable: true,
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
        shape: OceanBlue.cardShape,
        titleTextStyle: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w800),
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
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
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
          Card(
            margin: EdgeInsets.zero,
            color: OceanBlue.surface,
            elevation: 0,
            shape: OceanBlue.cardShape,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CommunityTag(post.category.label),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          post.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: OceanBlue.navy,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _ContentMenu(
                        label: 'Post options',
                        enabled: !_mutating,
                        isOwn: post.authorUid == widget.uid,
                        onSelected: (isOwn) =>
                            isOwn ? _confirmDelete() : _report(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${post.authorLabel(widget.uid)} · $date',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: OceanBlue.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SelectableText(
                    post.body,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: OceanBlue.ink,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              'Comments',
              style: theme.textTheme.titleLarge?.copyWith(
                color: OceanBlue.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            color: OceanBlue.surface,
            elevation: 0,
            shape: OceanBlue.cardShape,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Form(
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
                      decoration: _communityField(
                        'Write a comment',
                        helper: 'Up to 1,000 characters',
                        multiline: true,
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
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: const Text('Post comment'),
                    ),
                  ],
                ),
              ),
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
              margin: const EdgeInsets.only(bottom: 8),
              color: OceanBlue.surface,
              elevation: 0,
              shape: OceanBlue.cardShape,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${comment.authorLabel(widget.uid)} · '
                            '${localizations.formatMediumDate(comment.createdAt.toLocal())}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: OceanBlue.muted,
                            ),
                          ),
                        ),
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
                    SelectableText(
                      comment.body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: OceanBlue.ink,
                        height: 1.45,
                      ),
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
    color: OceanBlue.surface,
    surfaceTintColor: Colors.transparent,
    shape: OceanBlue.cardShape,
    iconColor: OceanBlue.navy,
    onSelected: onSelected,
    itemBuilder: (_) => [
      PopupMenuItem(
        value: isOwn,
        child: Row(
          children: [
            Icon(
              isOwn ? Icons.delete_outline_rounded : Icons.flag_outlined,
              color: isOwn
                  ? Theme.of(context).colorScheme.error
                  : OceanBlue.primary,
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(isOwn ? 'Delete' : 'Report')),
          ],
        ),
      ),
    ],
  );
}
