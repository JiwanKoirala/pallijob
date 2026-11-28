part of 'community_screen.dart';

class _CommunityReportDialog extends StatefulWidget {
  const _CommunityReportDialog({required this.submit, required this.isComment});

  final Future<CommunityReportOutcome> Function(CommunityReportReason, String)
  submit;
  final bool isComment;

  @override
  State<_CommunityReportDialog> createState() => _CommunityReportDialogState();
}

class _CommunityReportDialogState extends State<_CommunityReportDialog> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  CommunityReportReason? _reason;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final outcome = await widget.submit(_reason!, _note.text.trim());
      if (mounted) Navigator.of(context).pop(outcome);
    } catch (error) {
      if (!mounted) return;
      final message =
          error is FirebaseException && error.code == 'permission-denied'
          ? 'This content may be unavailable, or your community posting access may be paused.'
          : _communityError(
              error,
              'Could not submit your report. Please try again.',
            );
      setState(() {
        _submitting = false;
        _error = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_submitting,
    child: AlertDialog(
      scrollable: true,
      backgroundColor: OceanBlue.surface,
      surfaceTintColor: Colors.transparent,
      shape: OceanBlue.cardShape,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      titleTextStyle: Theme.of(context).textTheme.titleLarge
          ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w800),
      title: Text(widget.isComment ? 'Report comment' : 'Report post'),
      content: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your report is sent privately for review.',
              style: TextStyle(color: OceanBlue.muted),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<CommunityReportReason>(
              isExpanded: true,
              itemHeight: null,
              decoration: _communityField('Reason'),
              items: [
                for (final reason in CommunityReportReason.values)
                  DropdownMenuItem(value: reason, child: Text(reason.label)),
              ],
              validator: (reason) => reason == null ? 'Choose a reason.' : null,
              onChanged: _submitting ? null : (reason) => _reason = reason,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _note,
              enabled: !_submitting,
              minLines: 2,
              maxLines: 3,
              decoration: _communityField(
                'Note (optional)',
                helper: 'Up to 300 characters',
                multiline: true,
              ),
              validator: (note) =>
                  (note?.trim().runes.length ?? 0) > communityReportNoteLimit
                  ? 'Note must be 300 characters or fewer.'
                  : null,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Submitting…' : 'Submit report'),
        ),
      ],
    ),
  );
}
