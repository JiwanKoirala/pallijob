import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'student_cv.dart';
import 'student_cv_service.dart';

class StudentCvScreen extends StatefulWidget {
  const StudentCvScreen({super.key, this.service});

  final StudentCvService? service;

  @override
  State<StudentCvScreen> createState() => _StudentCvScreenState();
}

class _StudentCvScreenState extends State<StudentCvScreen> {
  late final _service = widget.service ?? FirestoreStudentCvService();
  final _formKey = GlobalKey<FormState>();
  final _controllers = {
    for (final section in StudentCvSection.values)
      section: TextEditingController(),
  };
  bool _loading = true;
  bool _loadFailed = false;
  bool _busy = false;
  bool _hasSavedCv = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final cv = await _service.load();
      if (!mounted) return;
      _fill(cv);
      _hasSavedCv = cv != null;
    } catch (_) {
      if (mounted) _loadFailed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fill(StudentCv? cv) {
    for (final entry in _controllers.entries) {
      entry.value.text = cv?.sections[entry.key] ?? '';
    }
  }

  StudentCv? _readForm() {
    final values = {
      for (final entry in _controllers.entries) entry.key: entry.value.text,
    };
    if (!_formKey.currentState!.validate()) return null;
    if (values.values.every((value) => value.trim().isEmpty)) {
      setState(() => _message = 'Enter content in at least one section.');
      return null;
    }
    return StudentCv(values);
  }

  Future<void> _save() async {
    final cv = _readForm();
    if (cv == null) return;
    await _write(
      () async {
        await _service.save(cv);
        if (!mounted) return;
        _fill(cv);
        _hasSavedCv = true;
      },
      success: 'CV saved.',
      failure:
          'Could not save your CV. Check your connection or sign in again.',
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
        shape: OceanBlue.cardShape,
        title: const Text('Delete CV?'),
        content: const Text(
          'This permanently deletes your private CV draft and clears the editor.',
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
    if (confirmed != true || !mounted || _busy) return;
    await _write(
      () async {
        await _service.delete();
        if (!mounted) return;
        _formKey.currentState?.reset();
        _fill(null);
        _hasSavedCv = false;
      },
      success: 'CV deleted.',
      failure:
          'Could not delete your CV. Check your connection or sign in again.',
    );
  }

  Future<void> _write(
    Future<void> Function() action, {
    required String success,
    required String failure,
  }) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
      if (mounted) _message = success;
    } catch (_) {
      if (mounted) _message = failure;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _preview() {
    final cv = _readForm();
    if (cv == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => StudentCvPreviewScreen(cv: cv)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        title: const Text(
          'My CV',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: OceanBlue.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: OceanBlue.navy,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(semanticsLabel: 'Loading CV'),
            )
          : _CvBody(
              child: _loadFailed
                  ? Column(
                      children: [
                        const Text(
                          'Could not load your CV. Check your connection or sign in again.',
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            color: OceanBlue.selection,
                            elevation: 0,
                            shape: OceanBlue.cardShape,
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Your CV is private',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: OceanBlue.navy,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'When sharing becomes available, employers will only receive your CV if you choose to share it when applying.',
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Leave out passport numbers, home addresses, and other sensitive details.',
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (!_hasSavedCv) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'No saved CV yet. Add at least one section to get started.',
                            ),
                          ],
                          for (final entry in _controllers.entries) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              key: ValueKey('cv-${entry.key.name}'),
                              controller: entry.value,
                              enabled: !_busy,
                              onChanged: (_) => setState(() => _message = null),
                              validator: (value) =>
                                  entry.key.validate(value ?? ''),
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              minLines: 2,
                              maxLines: 5,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                labelText: entry.key.label,
                                alignLabelWithHint: true,
                                filled: true,
                                fillColor: OceanBlue.surface,
                                border: OceanBlue.fieldOutline,
                                enabledBorder: OceanBlue.fieldOutline,
                                focusedBorder: OceanBlue.focusedFieldOutline,
                                errorMaxLines: 4,
                                counterText:
                                    '${entry.value.text.trim().runes.length}/${entry.key.limit}',
                              ),
                            ),
                          ],
                          if (_message case final message?) ...[
                            const SizedBox(height: 12),
                            Semantics(liveRegion: true, child: Text(message)),
                          ],
                          const SizedBox(height: 12),
                          if (_busy)
                            const LinearProgressIndicator(
                              semanticsLabel: 'Updating CV',
                            ),
                          FilledButton(
                            onPressed: _busy ? null : _save,
                            style: FilledButton.styleFrom(
                              backgroundColor: OceanBlue.primary,
                              foregroundColor: OceanBlue.surface,
                              minimumSize: const Size(0, 48),
                            ),
                            child: const Text('Save CV'),
                          ),
                          OutlinedButton(
                            onPressed: _busy ? null : _preview,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                            ),
                            child: const Text('Preview'),
                          ),
                          if (_hasSavedCv)
                            TextButton(
                              onPressed: _busy ? null : _delete,
                              style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .error,
                              ),
                              child: const Text('Delete CV'),
                            ),
                        ],
                      ),
                    ),
            ),
    );
  }
}

class StudentCvPreviewScreen extends StatelessWidget {
  const StudentCvPreviewScreen({super.key, required this.cv})
    : _title = 'CV Preview',
      applicantLabel = null,
      _useKoreanLabels = false;

  const StudentCvPreviewScreen.submitted({super.key, required this.cv})
    : _title = 'Submitted CV',
      applicantLabel = null,
      _useKoreanLabels = false;

  const StudentCvPreviewScreen.forEmployer({
    super.key,
    required this.cv,
    required this.applicantLabel,
  }) : _title = '지원 시 제출한 이력서',
       _useKoreanLabels = true;

  final StudentCv cv;
  final String _title;
  final String? applicantLabel;
  final bool _useKoreanLabels;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: AppBar(
        toolbarHeight: MediaQuery.textScalerOf(context).scale(44) + 12,
        leading: _useKoreanLabels && Navigator.canPop(context)
            ? IconButton(
                tooltip: '뒤로',
                onPressed: () => Navigator.maybePop(context),
                icon: const BackButtonIcon(),
              )
            : null,
        backgroundColor: OceanBlue.surface,
        foregroundColor: OceanBlue.navy,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _title,
          maxLines: 2,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _CvBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (applicantLabel case final name?)
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: OceanBlue.selection,
                  borderRadius: OceanBlue.cardRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: OceanBlue.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            for (final section in StudentCvSection.values)
              if (cv.sections[section] case final content?)
                Card(
                  margin: const EdgeInsets.only(top: 12),
                  color: OceanBlue.surface,
                  shape: OceanBlue.cardShape,
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _useKoreanLabels
                              ? section.koreanLabel
                              : section.label,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: OceanBlue.navy,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          content,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: OceanBlue.ink, height: 1.55),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _CvBody extends StatelessWidget {
  const _CvBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
    );
  }
}
