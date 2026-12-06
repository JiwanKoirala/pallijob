import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, mapEquals;
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/employer/employer_presentation.dart';
import 'package:pallijob/screens/job_posting_terms.dart';
import 'package:pallijob/screens/job_instance.dart';
import 'package:pallijob/screens/student/cv/student_cv_screen.dart';
import 'package:pallijob/screens/student/job_posting_terms_summary.dart';
import 'package:pallijob/screens/student/job_application_service.dart';
import 'package:pallijob/screens/student/student_job_matching.dart';
import 'package:pallijob/screens/student/job_translation_service.dart';
import 'package:pallijob/screens/student/student_visa_eligibility_screen.dart';
import 'package:pallijob/theme/ocean_blue.dart';
import 'package:pallijob/widgets/ocean_page_frame.dart';

AppBar _jobAppBar(String title) => AppBar(
  title: FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      title,
      style: const TextStyle(
        color: OceanBlue.navy,
        fontWeight: FontWeight.w800,
      ),
    ),
  ),
  backgroundColor: OceanBlue.surface,
  foregroundColor: OceanBlue.navy,
  surfaceTintColor: Colors.transparent,
);

class StudentJobListingsScreen extends StatefulWidget {
  const StudentJobListingsScreen({
    super.key,
    this.jobsStream,
    this.applicationService = const FirestoreJobApplicationService(),
    this.preferencesService = const FirestoreStudentJobPreferencesService(),
  });

  final Stream<List<StudentJobListing>>? jobsStream;
  final JobApplicationService applicationService;
  final StudentJobPreferencesService preferencesService;

  @override
  State<StudentJobListingsScreen> createState() =>
      _StudentJobListingsScreenState();
}

class _StudentJobListingsScreenState extends State<StudentJobListingsScreen> {
  late final Stream<List<StudentJobListing>> _jobsStream =
      widget.jobsStream ?? watchStudentJobs();
  late final Future<StudentJobPreferences> _preferencesFuture;
  final _searchController = TextEditingController();

  static const _allLocations = 'All Locations';
  static const _allWorkTypes = 'All Types';
  static const _allSchedules = 'All Schedules';

  String _searchQuery = '';
  String _selectedLocation = _allLocations;
  String _selectedWorkType = _allWorkTypes;
  String _selectedSchedule = _allSchedules;
  StudentJobPreferences? _savedPreferences;
  StudentJobPreferences? _editedPreferences;
  Object? _preferencesLoadError;
  bool _isSavingPreferences = false;
  String? _preferencesSaveError;

  @override
  void initState() {
    super.initState();
    _preferencesFuture = widget.preferencesService.loadPreferences();
    _preferencesFuture.then<void>(
      (preferences) {
        if (mounted) {
          setState(() {
            _savedPreferences = preferences;
            _preferencesLoadError = null;
          });
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (mounted) setState(() => _preferencesLoadError = error);
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: _jobAppBar('Search Jobs'),
      body: StreamBuilder<List<StudentJobListing>>(
        stream: _jobsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ListingsState(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load jobs',
              message: _errorMessage(snapshot.error),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _ListingsState(
              loading: true,
              title: 'Loading jobs',
              message: 'Please wait while we load available listings.',
            );
          }

          final jobs = (snapshot.data ?? const <StudentJobListing>[])
              .where((job) => job.isActive)
              .toList(growable: false);
          if (jobs.isEmpty) {
            return const _ListingsState(
              icon: Icons.work_outline_rounded,
              title: 'No jobs available yet',
              message: 'Please check back later for new opportunities.',
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth = MediaQuery.sizeOf(context).width >= 768
                  ? 680.0
                  : 480.0;
              final horizontalPadding = constraints.maxWidth < 400
                  ? 16.0
                  : 24.0;
              final locations = _locationsFor(jobs);
              final selectedLocation = locations.contains(_selectedLocation)
                  ? _selectedLocation
                  : _allLocations;
              final selectedWorkType =
                  _selectedWorkType == _allWorkTypes ||
                      jobWorkTypes.contains(_selectedWorkType)
                  ? _selectedWorkType
                  : _allWorkTypes;
              final selectedSchedule =
                  _selectedSchedule == _allSchedules ||
                      jobSchedules.contains(_selectedSchedule)
                  ? _selectedSchedule
                  : _allSchedules;
              final normalizedQuery = _searchQuery.trim().toLowerCase();
              final filteredJobs = jobs
                  .where((job) {
                    final matchesSearch =
                        normalizedQuery.isEmpty ||
                        job.title.toLowerCase().contains(normalizedQuery) ||
                        job.location.toLowerCase().contains(normalizedQuery);
                    final matchesLocation =
                        selectedLocation == _allLocations ||
                        job.location.trim().toLowerCase() ==
                            selectedLocation.toLowerCase();
                    final matchesWorkType =
                        selectedWorkType == _allWorkTypes ||
                        job.workType == selectedWorkType;
                    final matchesSchedule =
                        selectedSchedule == _allSchedules ||
                        job.schedule == selectedSchedule;
                    return matchesSearch &&
                        matchesLocation &&
                        matchesWorkType &&
                        matchesSchedule;
                  })
                  .toList(growable: true);
              final savedPreferences = _savedPreferences;
              if (savedPreferences != null && !savedPreferences.isEmpty) {
                final indexedJobs = filteredJobs.indexed.toList();
                indexedJobs.sort((first, second) {
                  final scoreDifference =
                      _matchCount(second.$2, savedPreferences) -
                      _matchCount(first.$2, savedPreferences);
                  return scoreDifference != 0
                      ? scoreDifference
                      : first.$1.compareTo(second.$1);
                });
                filteredJobs
                  ..clear()
                  ..addAll(indexedJobs.map((entry) => entry.$2));
              }

              final activeFilters = [
                if (selectedLocation != _allLocations) selectedLocation,
                if (selectedWorkType != _allWorkTypes) selectedWorkType,
                if (selectedSchedule != _allSchedules) selectedSchedule,
              ];

              return ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  8,
                  horizontalPadding,
                  32,
                ),
                itemCount: filteredJobs.isEmpty ? 1 : filteredJobs.length + 1,
                separatorBuilder: (_, index) =>
                    SizedBox(height: index == 0 ? 8 : 12),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: contentWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const ValueKey('job-search-field'),
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onChanged: (value) =>
                                  setState(() => _searchQuery = value),
                              decoration: const InputDecoration(
                                labelText: 'Title or location',
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: OceanBlue.primary,
                                ),
                                filled: true,
                                fillColor: OceanBlue.surface,
                                border: OutlineInputBorder(
                                  borderRadius: OceanBlue.controlRadius,
                                  borderSide: BorderSide(
                                    color: OceanBlue.border,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: OceanBlue.controlRadius,
                                  borderSide: BorderSide(
                                    color: OceanBlue.border,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: OceanBlue.controlRadius,
                                  borderSide: BorderSide(
                                    color: OceanBlue.primary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _ListingsPanel(
                              key: const PageStorageKey('job-filters-panel'),
                              child: ExpansionTile(
                                key: const ValueKey('job-filters'),
                                leading: const Icon(
                                  Icons.tune_rounded,
                                  color: OceanBlue.primary,
                                ),
                                title: const Text('Filters'),
                                childrenPadding: const EdgeInsets.fromLTRB(
                                  12,
                                  0,
                                  12,
                                  12,
                                ),
                                children: [
                                  _ListingsDropdown(
                                    key: const ValueKey('job-location-filter'),
                                    label: 'Location',
                                    value: selectedLocation,
                                    options: [_allLocations, ...locations],
                                    onChanged: (value) => setState(
                                      () => _selectedLocation = value,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _ListingsDropdown(
                                    key: const ValueKey('job-work-type-filter'),
                                    label: 'Work type',
                                    value: selectedWorkType,
                                    options: [_allWorkTypes, ...jobWorkTypes],
                                    onChanged: (value) => setState(
                                      () => _selectedWorkType = value,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _ListingsDropdown(
                                    key: const ValueKey('job-schedule-filter'),
                                    label: 'Schedule',
                                    value: selectedSchedule,
                                    options: [_allSchedules, ...jobSchedules],
                                    onChanged: (value) => setState(
                                      () => _selectedSchedule = value,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (activeFilters.isNotEmpty ||
                                normalizedQuery.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  for (final filter in activeFilters)
                                    Chip(
                                      backgroundColor: OceanBlue.selection,
                                      side: const BorderSide(
                                        color: OceanBlue.border,
                                      ),
                                      labelStyle: const TextStyle(
                                        color: OceanBlue.navy,
                                      ),
                                      label: Text(filter),
                                    ),
                                  TextButton(
                                    key: const ValueKey('clear-job-filters'),
                                    onPressed: _clearFilters,
                                    child: const Text('Clear filters'),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 8),
                            _matchingPreferencesPanel(locations),
                            const SizedBox(height: 12),
                            Text(
                              filteredJobs.length == 1
                                  ? '1 job found'
                                  : '${filteredJobs.length} jobs found',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: OceanBlue.navy,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            if (filteredJobs.isEmpty) ...[
                              const SizedBox(height: 32),
                              const _ListingsState(
                                icon: Icons.search_off_rounded,
                                title: 'No matching jobs',
                                message: 'Try changing or clearing your search and filters.',
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  final job = filteredJobs[index - 1];
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentWidth),
                      child: _JobCard(
                        job: job,
                        matchCount:
                            savedPreferences == null || savedPreferences.isEmpty
                            ? null
                            : _matchCount(job, savedPreferences),
                        preferenceCount: savedPreferences?.selectedCount ?? 0,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StudentJobDetailsScreen(
                              job: job,
                              watchUpdates: widget.jobsStream == null,
                              applicationService: widget.applicationService,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ).withOceanPageFrame(),
    );
  }

  List<String> _locationsFor(List<StudentJobListing> jobs) {
    final locationsByKey = <String, String>{};
    for (final job in jobs) {
      final location = job.location.trim();
      if (location.isEmpty || location == 'Not provided') continue;
      locationsByKey.putIfAbsent(location.toLowerCase(), () => location);
    }
    final locations = locationsByKey.values.toList()..sort();
    return locations;
  }

  Widget _matchingPreferencesPanel(List<String> locations) {
    return FutureBuilder<StudentJobPreferences>(
      future: _preferencesFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Card(
            color: OceanBlue.surface,
            elevation: 0,
            shape: OceanBlue.cardShape,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                _preferencesErrorMessage(
                  snapshot.error ?? _preferencesLoadError,
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: const Color(0xFF9B2C2C)),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const LinearProgressIndicator(
            color: OceanBlue.primary,
            minHeight: 2,
          );
        }

        final preferences =
            _editedPreferences ?? _savedPreferences ?? snapshot.data!;
        final locationOptions = <String>[
          ...locations,
          if (preferences.preferredLocation != null &&
              !locations.any(
                (location) =>
                    location.toLowerCase() ==
                    preferences.preferredLocation!.toLowerCase(),
              ))
            preferences.preferredLocation!,
        ];
        return _ListingsPanel(
          key: const PageStorageKey('job-matching-preferences-panel'),
          child: ExpansionTile(
            key: const ValueKey('job-matching-preferences'),
            leading: const Icon(Icons.adjust_rounded, color: OceanBlue.primary),
            title: const Text('Matching preferences'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                preferences.isEmpty
                    ? 'Optional — no preferences selected'
                    : '${preferences.selectedCount} of 3 preferences selected',
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Preference matches are informational only and do not determine legal work eligibility.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: OceanBlue.muted),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                key: const ValueKey('preferred-job-location'),
                isExpanded: true,
                itemHeight: null,
                initialValue: preferences.preferredLocation,
                decoration: const InputDecoration(
                  labelText: 'Preferred location',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No preference'),
                  ),
                  ...locationOptions.map(
                    (location) => DropdownMenuItem<String?>(
                      value: location,
                      child: Text(location),
                    ),
                  ),
                ],
                onChanged: _isSavingPreferences
                    ? null
                    : (value) => _editPreferences(
                        preferences,
                        preferredLocation: value,
                        clearLocation: value == null,
                      ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const ValueKey('preferred-job-work-type'),
                isExpanded: true,
                itemHeight: null,
                initialValue: preferences.preferredWorkType,
                decoration: const InputDecoration(
                  labelText: 'Preferred work type',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No preference'),
                  ),
                  ...jobWorkTypes.map(
                    (value) => DropdownMenuItem<String?>(
                      value: value,
                      child: Text(value),
                    ),
                  ),
                ],
                onChanged: _isSavingPreferences
                    ? null
                    : (value) => _editPreferences(
                        preferences,
                        preferredWorkType: value,
                        clearWorkType: value == null,
                      ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: const ValueKey('preferred-job-schedule'),
                isExpanded: true,
                itemHeight: null,
                initialValue: preferences.preferredSchedule,
                decoration: const InputDecoration(
                  labelText: 'Preferred schedule',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No preference'),
                  ),
                  ...jobSchedules.map(
                    (value) => DropdownMenuItem<String?>(
                      value: value,
                      child: Text(value),
                    ),
                  ),
                ],
                onChanged: _isSavingPreferences
                    ? null
                    : (value) => _editPreferences(
                        preferences,
                        preferredSchedule: value,
                        clearSchedule: value == null,
                      ),
              ),
              if (_preferencesSaveError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _preferencesSaveError!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: const Color(0xFF9B2C2C)),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('save-job-preferences'),
                  onPressed: _isSavingPreferences || _editedPreferences == null
                      ? null
                      : () => _savePreferences(_editedPreferences!),
                  child: _isSavingPreferences
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: OceanBlue.surface,
                          ),
                        )
                      : const Text('Save Preferences'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _editPreferences(
    StudentJobPreferences current, {
    String? preferredLocation,
    String? preferredWorkType,
    String? preferredSchedule,
    bool clearLocation = false,
    bool clearWorkType = false,
    bool clearSchedule = false,
  }) {
    setState(() {
      _editedPreferences = StudentJobPreferences(
        preferredLocation: clearLocation
            ? null
            : preferredLocation ?? current.preferredLocation,
        preferredWorkType: clearWorkType
            ? null
            : preferredWorkType ?? current.preferredWorkType,
        preferredSchedule: clearSchedule
            ? null
            : preferredSchedule ?? current.preferredSchedule,
      );
      _preferencesSaveError = null;
    });
  }

  Future<void> _savePreferences(StudentJobPreferences preferences) async {
    setState(() {
      _isSavingPreferences = true;
      _preferencesSaveError = null;
    });
    try {
      await widget.preferencesService.savePreferences(preferences);
      if (!mounted) return;
      setState(() {
        _savedPreferences = preferences;
        _editedPreferences = null;
        _isSavingPreferences = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Matching preferences saved.')),
        );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _preferencesSaveError = _preferencesErrorMessage(error);
        _isSavingPreferences = false;
      });
    }
  }

  int _matchCount(StudentJobListing job, StudentJobPreferences preferences) {
    return countPreferenceMatches(
      preferences: preferences,
      location: job.location,
      workType: job.workType,
      schedule: job.schedule,
    );
  }

  String _preferencesErrorMessage(Object? error) {
    if (error is StudentJobPreferencesException) return error.message;
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Firestore denied access to matching preferences. Check your student profile rules.';
    }
    return 'Could not load or save matching preferences. Please try again.';
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedLocation = _allLocations;
      _selectedWorkType = _allWorkTypes;
      _selectedSchedule = _allSchedules;
    });
  }

  String _errorMessage(Object? error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'You do not have permission to view job listings. Sign in with a valid account and make sure the Firestore job read rules are deployed.';
    }
    if (error is FirebaseException &&
        (error.code == 'unavailable' ||
            error.code == 'network-request-failed')) {
      return 'Check your internet connection and try again.';
    }
    return 'Something went wrong while loading jobs. Please try again later.';
  }
}

Stream<List<StudentJobListing>> watchStudentJobs({int? limit}) async* {
  final latestJobs = FirebaseFirestore.instance
      .collection('jobs')
      .orderBy('createdAt', descending: true);
  if (limit == null) {
    yield* latestJobs.snapshots().map(
      (snapshot) => snapshot.docs
          .where((job) => isActiveJob(job.data()))
          .map(StudentJobListing.fromDocument)
          .toList(growable: false),
    );
    return;
  }

  // Legacy documents have no jobStatus. Expand the preview window only
  // when closed listings occupy slots in a full result.
  var window = limit;
  while (true) {
    var expand = false;
    await for (final snapshot
        in latestJobs.limit(window).snapshots(includeMetadataChanges: true)) {
      final active = snapshot.docs
          .where((job) => isActiveJob(job.data()))
          .take(limit)
          .map(StudentJobListing.fromDocument)
          .toList(growable: false);
      if (active.length < limit &&
          snapshot.docs.length == window &&
          !snapshot.metadata.isFromCache) {
        expand = true;
        break;
      }
      yield active;
    }
    if (!expand) return;
    window *= 2;
  }
}

class StudentJobListing {
  const StudentJobListing({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.requirements,
    required this.employerId,
    required this.createdAt,
    this.createdAtTimestamp,
    this.employerDisplayName,
    this.workType,
    this.schedule,
    this.hourlyWage,
    this.visaRequirements = const [],
    this.isReferral = false,
    this.jobStatus = 'active',
    this.workplaceName,
    this.workingHours,
    this.vacancies,
    this.employerContact,
  });

  factory StudentJobListing.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data()!;
    final createdAt = data['createdAt'];
    final timestamp = createdAt is Timestamp ? createdAt : null;

    return StudentJobListing(
      id: document.id,
      title: _readText(data, 'title', fallback: 'Untitled job'),
      description: _readText(data, 'description'),
      location: _readText(data, 'location'),
      requirements: _readText(data, 'requirements'),
      employerId: _readText(data, 'employerId', fallback: ''),
      employerDisplayName: readEmployerDisplayName(data['employerDisplayName']),
      createdAt: timestamp?.toDate(),
      createdAtTimestamp: timestamp,
      workType: _readOptionalText(data, 'workType'),
      schedule: _readOptionalText(data, 'schedule'),
      hourlyWage: readJobHourlyWage(data['hourlyWage']),
      visaRequirements: readJobVisaRequirements(data['visaRequirements']),
      isReferral: data['referralAuthorId'] is String,
      jobStatus: _readText(data, 'jobStatus', fallback: 'active'),
      workplaceName: _readOptionalText(data, 'workplaceName'),
      workingHours: _readOptionalText(data, 'workingHours'),
      vacancies: data['vacancies'] is int ? data['vacancies'] as int : null,
      employerContact: _readOptionalText(data, 'employerContact'),
    );
  }

  final String id;
  final String title;
  final String description;
  final String location;
  final String requirements;
  final String employerId;
  final String? employerDisplayName;
  final bool isReferral;
  final String jobStatus;
  final String? workplaceName;
  final String? workingHours;
  final int? vacancies;
  final String? employerContact;

  bool get isActive => jobStatus == 'active';
  bool get isContactReferral => isReferral && employerId.isEmpty;
  final DateTime? createdAt;
  final Timestamp? createdAtTimestamp;
  final String? workType;
  final String? schedule;
  final int? hourlyWage;
  final List<String> visaRequirements;

  static String? _readOptionalText(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static String _readText(
    Map<String, dynamic> data,
    String key, {
    String fallback = 'Not provided',
  }) {
    final value = data[key];
    if (value is! String || value.trim().isEmpty) return fallback;
    return value;
  }
}

class StudentJobDetailsScreen extends StatefulWidget {
  const StudentJobDetailsScreen({
    super.key,
    required this.job,
    this.isEmployerView = false,
    this.watchUpdates = false,
    this.applicationService = const FirestoreJobApplicationService(),
    this.visaGuidanceService = const FirestoreStudentVisaGuidanceService(),
    this.translationService = const PlatformJobTranslationService(),
  });

  final StudentJobListing job;
  final bool isEmployerView;
  final bool watchUpdates;
  final JobApplicationService applicationService;
  final StudentVisaGuidanceService visaGuidanceService;
  final JobTranslationService translationService;

  @override
  State<StudentJobDetailsScreen> createState() =>
      _StudentJobDetailsScreenState();
}

class _StudentJobDetailsScreenState extends State<StudentJobDetailsScreen> {
  late final _jobUpdates = FirebaseFirestore.instance
      .collection('jobs')
      .doc(widget.job.id)
      .snapshots();
  late Future<JobApplicationStatus> _applicationStatus;
  bool _isSubmitting = false;
  bool _showEnglish = false;
  bool _isTranslating = false;
  bool _translationRequested = false;
  int _translationGeneration = 0;
  TranslatedJobContent? _translatedContent;
  Object? _translationError;
  JobTranslationProgress _translationProgress =
      JobTranslationProgress.checkingModels;

  bool get _usesApplications =>
      !widget.isEmployerView &&
      widget.job.isActive &&
      !widget.job.isContactReferral;

  @override
  void initState() {
    super.initState();
    if (!widget.watchUpdates) {
      _applicationStatus = _loadApplicationStatus();
    }
  }

  Future<JobApplicationStatus> _loadApplicationStatus() => _usesApplications
      ? widget.applicationService.getStatus(widget.job.id)
      : Future.value(JobApplicationStatus.studentRoleRequired);

  @override
  Widget build(BuildContext context) {
    if (widget.watchUpdates) {
      return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _jobUpdates,
        builder: (context, snapshot) {
          final document = snapshot.data;
          if (snapshot.hasError ||
              (document != null &&
                  (!document.exists ||
                      document.data()?['createdAt'] !=
                          widget.job.createdAtTimestamp))) {
            final strings = RoleAwareStrings(isEmployer: widget.isEmployerView);
            return Scaffold(
              appBar: _jobAppBar(
                strings.text(english: 'Job Details', korean: '공고 상세 정보'),
              ),
              body: Center(
                child: Text(
                  strings.text(
                    english: 'This listing is unavailable.',
                    korean: '공고를 확인할 수 없습니다.',
                  ),
                ),
              ),
            );
          }
          return StudentJobDetailsScreen(
            job: document == null
                ? widget.job
                : StudentJobListing.fromDocument(document),
            isEmployerView: widget.isEmployerView,
            applicationService: widget.applicationService,
            visaGuidanceService: widget.visaGuidanceService,
            translationService: widget.translationService,
          );
        },
      );
    }
    if (!_usesApplications) return _buildDetails(context);

    return FutureBuilder<JobApplicationStatus>(
      future: _applicationStatus,
      builder: (context, snapshot) =>
          _buildDetails(context, application: snapshot),
    );
  }

  Widget _buildDetails(
    BuildContext context, {
    AsyncSnapshot<JobApplicationStatus>? application,
  }) {
    final strings = RoleAwareStrings(isEmployer: widget.isEmployerView);
    final status = application?.data;
    final pinApply =
        status == JobApplicationStatus.canApply ||
        status == JobApplicationStatus.alreadyApplied;
    return Scaffold(
      backgroundColor: OceanBlue.background,
      appBar: widget.isEmployerView
          ? employerAppBar(context, '공고 상세 정보')
          : _jobAppBar('Job Details'),
      bottomNavigationBar: pinApply
          ? _ApplyBar(child: _applyButton(application!))
          : null,
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360 ? 20.0 : 28.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                20,
                horizontalPadding,
                32,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width >= 768
                        ? 680
                        : 480,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                              Text(
                                _displayContent(
                                  JobInformationField.title,
                                  widget.job.title,
                                ),
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      color: OceanBlue.navy,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: OceanBlue.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      _displayContent(
                                        JobInformationField.location,
                                        widget.job.location,
                                      ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(color: OceanBlue.muted),
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.job.isReferral)
                                Chip(label: Text(strings.studentReferral)),
                              if (widget.job.hourlyWage case final wage?) ...[
                                const SizedBox(height: 12),
                                JobHourlyPay(
                                  wage: wage,
                                  isEmployer: widget.isEmployerView,
                                  color: OceanBlue.primary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<bool>(
                        key: const ValueKey('job-language-toggle'),
                        direction:
                            MediaQuery.textScalerOf(context).scale(14) > 21
                            ? Axis.vertical
                            : Axis.horizontal,
                        style: SegmentedButton.styleFrom(
                          foregroundColor: OceanBlue.navy,
                          selectedForegroundColor: OceanBlue.navy,
                          backgroundColor: OceanBlue.surface,
                          selectedBackgroundColor: OceanBlue.selection,
                          side: const BorderSide(color: OceanBlue.border),
                        ),
                        segments: [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text(
                              strings.text(english: 'Original', korean: '원문'),
                            ),
                            icon: Icon(Icons.article_outlined),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text(
                              strings.text(english: 'English', korean: '영어'),
                            ),
                            icon: Icon(Icons.translate_rounded),
                          ),
                        ],
                        selected: {_showEnglish},
                        onSelectionChanged: (selection) {
                          final showEnglish = selection.first;
                          setState(() => _showEnglish = showEnglish);
                          if (showEnglish) _requestTranslation();
                        },
                      ),
                      if (_showEnglish) ...[
                        const SizedBox(height: 12),
                        _translationStatus(strings),
                      ],
                      if (widget.job.visaRequirements.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _JobDetailSection(
                          title: strings.text(
                            english: 'Employer-declared visa requirements',
                            korean: '고용주가 명시한 지원 가능 비자 유형',
                          ),
                          content: widget.job.visaRequirements.join(', '),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.text(
                            english:
                                'Verify your work authorization separately.',
                            korean: '취업 허가 여부는 별도로 확인해 주세요.',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _JobDetailSection(
                        title: strings.text(
                          english: 'Work type',
                          korean: '근무 형태',
                        ),
                        content: widget.job.workType == null
                            ? strings.text(
                                english: 'Not specified',
                                korean: '미지정',
                              )
                            : strings.workType(widget.job.workType!),
                      ),
                      const SizedBox(height: 12),
                      _JobDetailSection(
                        title: strings.text(
                          english: 'Schedule',
                          korean: '근무 일정',
                        ),
                        content: widget.job.schedule == null
                            ? strings.text(
                                english: 'Not specified',
                                korean: '미지정',
                              )
                            : jobSchedules.contains(widget.job.schedule)
                            ? strings.schedule(widget.job.schedule!)
                            : _displayContent(
                                JobInformationField.schedule,
                                widget.job.schedule!,
                              ),
                      ),
                      const SizedBox(height: 18),
                      _JobDetailSection(
                        title: strings.text(
                          english: 'Description',
                          korean: '상세 설명',
                        ),
                        content: _displayContent(
                          JobInformationField.description,
                          widget.job.description,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _JobDetailSection(
                        title: strings.text(
                          english: 'Requirements',
                          korean: '지원 요건',
                        ),
                        content: _displayContent(
                          JobInformationField.requirements,
                          widget.job.requirements,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _JobDetailSection(
                        title: strings.text(english: 'Employer', korean: '고용주'),
                        content:
                            widget.job.employerDisplayName ??
                            strings.text(
                              english: 'Employer name unavailable',
                              korean: '고용주 이름 정보 없음',
                            ),
                      ),
                      const SizedBox(height: 16),
                      _JobDetailSection(
                        title: strings.text(english: 'Posted', korean: '등록일'),
                        content: _formatDate(widget.job.createdAt, strings),
                      ),
                      const SizedBox(height: 24),
                      if (widget.job.workplaceName case final workplace?)
                        _JobDetailSection(
                          title: strings.workplace,
                          content: workplace,
                        ),
                      if (widget.job.workingHours case final hours?)
                        _JobDetailSection(
                          title: strings.workingHours,
                          content: hours,
                        ),
                      if (widget.job.vacancies case final vacancies?)
                        _JobDetailSection(
                          title: strings.vacancies,
                          content: '$vacancies',
                        ),
                      if (widget.job.isActive &&
                          widget.job.isContactReferral &&
                          widget.job.employerContact != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          strings.text(
                            english: 'Contact the employer directly to apply.',
                            korean: '지원하려면 고용주에게 직접 연락하세요.',
                          ),
                        ),
                        SelectableText(
                          widget.job.employerContact!,
                          semanticsLabel:
                              '${strings.employerContact} ${widget.job.employerContact}',
                        ),
                      ],
                      if (!widget.job.isActive)
                        Text(
                          strings.text(
                            english: 'This listing is closed.',
                            korean: '마감된 공고입니다.',
                          ),
                        ),
                      if (!widget.isEmployerView)
                        OutlinedButton.icon(
                          key: const ValueKey('check-visa-eligibility'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => StudentVisaEligibilityScreen(
                                jobId: widget.job.id,
                                guidanceService: widget.visaGuidanceService,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.info_outline_rounded),
                          label: const Text('Check Visa Eligibility'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: OceanBlue.primary,
                            side: const BorderSide(color: OceanBlue.primary),
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: OceanBlue.controlRadius,
                            ),
                          ),
                        ),
                      if (application != null && !pinApply) ...[
                        const SizedBox(height: 14),
                        _applyButton(application),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ).withOceanPageFrame(),
    );
  }

  static Map<JobInformationField, String> _translationContent(
    StudentJobListing job,
  ) {
    final location = job.location.trim();
    final schedule = job.schedule;
    final values = {
      JobInformationField.title: job.title,
      JobInformationField.description: job.description,
      JobInformationField.requirements: job.requirements,
      if (containsKorean(location)) JobInformationField.location: location,
      if (schedule != null &&
          !jobSchedules.contains(schedule) &&
          containsKorean(schedule))
        JobInformationField.schedule: schedule,
    };
    return {
      for (final entry in values.entries)
        if (entry.value.trim().isNotEmpty &&
            entry.value != 'Not provided' &&
            entry.value != 'Untitled job' &&
            (!kIsWeb || containsKorean(entry.value)))
          entry.key: entry.value.trim(),
    };
  }

  Future<void> _requestTranslation({bool retry = false}) async {
    if (_isTranslating || (_translationRequested && !retry)) return;

    final content = _translationContent(widget.job);
    final generation = ++_translationGeneration;
    bool isCurrent() => mounted && generation == _translationGeneration;

    setState(() {
      _translationRequested = true;
      _isTranslating = true;
      _translationProgress = JobTranslationProgress.checkingModels;
      _translationError = content.isEmpty
          ? const JobTranslationContentMissingException()
          : null;
      _translatedContent = null;
    });
    if (content.isEmpty) {
      setState(() => _isTranslating = false);
      return;
    }

    try {
      final result = await widget.translationService.translate(
        JobTranslationRequest(originalContent: Map.unmodifiable(content)),
        onProgress: (progress) {
          if (!isCurrent()) return;
          setState(() => _translationProgress = progress);
        },
      );
      for (final entry in content.entries) {
        final translated = result.content[entry.key]?.trim();
        if (translated == null ||
            translated.isEmpty ||
            (translated == entry.value && containsKorean(entry.value))) {
          throw const JobTranslationIncompleteException();
        }
      }
      if (!isCurrent()) return;
      setState(() {
        _translatedContent = result;
        _isTranslating = false;
      });
    } catch (error) {
      if (!isCurrent()) return;
      setState(() {
        _translationError = error;
        _isTranslating = false;
      });
    }
  }

  String _displayContent(JobInformationField field, String original) {
    if (!_showEnglish || _isTranslating || _translationError != null) {
      return original;
    }
    return _translatedContent?.content[field]?.trim() ?? original;
  }

  Widget _translationStatus(RoleAwareStrings strings) {
    if (_isTranslating) {
      final englishMessage = switch (_translationProgress) {
        JobTranslationProgress.checkingModels =>
          'Checking for downloaded Korean and English models...',
        JobTranslationProgress.downloadingModels => 'Preparing language models. Internet may be required the first time; models use device storage.',
        JobTranslationProgress.translating => 'Translating on your device...',
      };
      final koreanMessage = switch (_translationProgress) {
        JobTranslationProgress.checkingModels =>
          '다운로드된 한국어·영어 번역 모델을 확인하고 있습니다…',
        JobTranslationProgress.downloadingModels =>
          '번역 모델을 준비하고 있습니다. 최초 사용 시 인터넷 연결이 필요할 수 있습니다.',
        JobTranslationProgress.translating => '기기에서 번역 중…',
      };
      return Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: OceanBlue.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.text(english: englishMessage, korean: koreanMessage),
            ),
          ),
        ],
      );
    }

    final error = _translationError;
    if (error is JobTranslationUnavailableException) {
      return _TranslationMessage(
        message: strings.text(
          english: 'English translation is unavailable until a translation provider is selected and securely integrated. Original job information is shown below.',
          korean: '번역 서비스가 안전하게 연결되기 전까지 영어 번역을 사용할 수 없습니다. 아래에 원문을 표시합니다.',
        ),
      );
    }
    if (error is JobTranslationUnsupportedPlatformException) {
      return _TranslationMessage(
        message: strings.text(
          english: kIsWeb
              ? 'This browser cannot translate Korean to English on this device. Original information is shown below. Try an up-to-date supported desktop browser.'
              : 'Translation unavailable on this device. Apple Translation requires a supported iOS version and device; Android uses on-device translation. Original information is shown below.',
          korean: '이 기기에서는 번역을 사용할 수 없습니다. 원문은 변경되지 않으며 아래에 표시됩니다.',
        ),
      );
    }
    if (error is JobTranslationModelDownloadException) {
      return _TranslationMessage(
        message: strings.text(
          english: 'Could not prepare the Korean and English translation resources. Check your internet connection and allow language downloads, then try again. First setup may need internet and uses device storage; downloaded resources are reused later.',
          korean:
              '한국어·영어 번역 리소스를 준비하지 못했습니다. 네트워크와 언어 다운로드 설정을 확인한 후 다시 시도해 주세요.',
        ),
        action: TextButton(
          onPressed: () => _requestTranslation(retry: true),
          child: Text(strings.text(english: 'Try again', korean: '다시 시도')),
        ),
      );
    }
    if (error is JobTranslationContentMissingException) {
      return _TranslationMessage(
        message: strings.text(
          english: kIsWeb
              ? 'There is no Korean listing text to translate. Original information is shown below.'
              : 'There is no job title or other listing content available to translate. Original information is shown below.',
          korean: '번역할 한국어 공고 내용이 없습니다. 아래에 원문을 표시합니다.',
        ),
      );
    }
    if (error != null) {
      return _TranslationMessage(
        message: strings.text(
          english: 'We could not translate all job information. Original information is shown below.',
          korean: '공고 정보를 모두 번역하지 못했습니다. 아래에 원문을 표시합니다.',
        ),
        action: TextButton(
          onPressed: () => _requestTranslation(retry: true),
          child: Text(strings.text(english: 'Try again', korean: '다시 시도')),
        ),
      );
    }
    if (_translatedContent != null) {
      return _TranslationMessage(
        message: strings.text(
          english: 'English translation. The original listing is unchanged. Language resources are stored on this device and may be reused offline.',
          korean:
              '영어 번역입니다. 원본 공고는 변경되지 않았으며 번역 리소스는 기기에 저장되어 오프라인에서도 사용할 수 있습니다.',
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  void didUpdateWidget(covariant StudentJobDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedJob = oldWidget.job.id != widget.job.id;
    if (changedJob ||
        !mapEquals(
          _translationContent(oldWidget.job),
          _translationContent(widget.job),
        )) {
      _translationGeneration++;
      _showEnglish = false;
      _isTranslating = false;
      _translationRequested = false;
      _translatedContent = null;
      _translationError = null;
      _translationProgress = JobTranslationProgress.checkingModels;
    }
    if (changedJob ||
        oldWidget.isEmployerView != widget.isEmployerView ||
        oldWidget.job.isContactReferral != widget.job.isContactReferral ||
        oldWidget.job.isActive != widget.job.isActive) {
      _applicationStatus = _loadApplicationStatus();
    }
  }

  Widget _applyButton(AsyncSnapshot<JobApplicationStatus> snapshot) {
    if (snapshot.hasError) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _applicationStatusError(snapshot.error),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: const Color(0xFF9B2C2C)),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              setState(() {
                _applicationStatus = widget.applicationService.getStatus(
                  widget.job.id,
                );
              });
            },
            child: const Text('Retry'),
          ),
        ],
      );
    }

    if (!snapshot.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: OceanBlue.primary),
      );
    }

    final status = snapshot.data!;
    if (status == JobApplicationStatus.alreadyApplied) {
      return FilledButton.icon(
        onPressed: null,
        style: FilledButton.styleFrom(minimumSize: const Size(0, 54)),
        icon: const Icon(Icons.check_circle_outline_rounded),
        label: const Text('Applied'),
      );
    }
    if (status == JobApplicationStatus.unauthenticated ||
        status == JobApplicationStatus.studentRoleRequired) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            status == JobApplicationStatus.unauthenticated
                ? 'Sign in with a student account to apply.'
                : 'Only student accounts can apply for jobs.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: OceanBlue.muted),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: null, child: const Text('Apply for Job')),
        ],
      );
    }

    return FilledButton.icon(
      key: const ValueKey('apply-for-job'),
      onPressed: _isSubmitting ? null : _confirmApplication,
      style: FilledButton.styleFrom(
        backgroundColor: OceanBlue.primary,
        foregroundColor: OceanBlue.surface,
        minimumSize: const Size(0, 54),
        shape: const RoundedRectangleBorder(
          borderRadius: OceanBlue.controlRadius,
        ),
      ),
      icon: _isSubmitting
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: OceanBlue.surface,
              ),
            )
          : const Icon(Icons.send_outlined),
      label: Text(_isSubmitting ? 'Applying…' : 'Apply for Job'),
    );
  }

  String _applicationStatusError(Object? error) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Could not verify your application status. Check that you are signed in as a student and application read rules are deployed.';
    }
    return 'Could not verify your application status. Please check your connection and try again.';
  }

  Future<void> _confirmApplication() async {
    final job = widget.job;
    final service = widget.applicationService;
    final confirmation = await showDialog<({SavedApplicationCv? approvedCv})>(
      context: context,
      builder: (_) =>
          _JobApplicationDialog(jobTitle: job.title, service: service),
    );
    if (confirmation == null || !mounted || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final createdAt = job.createdAt;
      await service.apply(
        job.id,
        expectedEmployerId: job.employerId,
        expectedJobCreatedAt:
            job.createdAtTimestamp ??
            (createdAt == null ? null : Timestamp.fromDate(createdAt)),
        approvedCv: confirmation.approvedCv,
      );
      if (!mounted) return;
      setState(() {
        _applicationStatus = Future.value(JobApplicationStatus.alreadyApplied);
      });
      _showApplicationMessage('Application submitted successfully.');
    } on JobApplicationException catch (error) {
      if (!mounted) return;
      _showApplicationMessage(error.message, isError: true);
      if (error is JobAlreadyAppliedException) {
        setState(() {
          _applicationStatus = Future.value(
            JobApplicationStatus.alreadyApplied,
          );
        });
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      _showApplicationMessage(_firebaseApplicationError(error), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _firebaseApplicationError(FirebaseException error) {
    return switch (error.code) {
      'permission-denied' => 'Your application was denied. Sign in with a student account and make sure the application Firestore rules are deployed.',
      'already-exists' => 'You have already applied for this job.',
      'unavailable' || 'network-request-failed' =>
        'Could not reach Firebase. Check your connection and try again.',
      _ =>
        'Could not submit your application${error.message == null ? '.' : ': ${error.message}'}',
    };
  }

  void _showApplicationMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? const Color(0xFF9B2C2C) : null,
        ),
      );
  }

  String _formatDate(DateTime? date, RoleAwareStrings strings) {
    if (date == null) {
      return strings.text(english: 'Not available', korean: '정보 없음');
    }
    final local = date.toLocal();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    if (strings.isEmployer) {
      return '${local.year}년 ${local.month}월 ${local.day}일 '
          '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
    }
    return '${local.year}-${twoDigits(local.month)}-${twoDigits(local.day)} '
        '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
  }
}

class _ApplyBar extends StatelessWidget {
  const _ApplyBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: OceanBlue.surface,
      border: Border(top: BorderSide(color: OceanBlue.border)),
    ),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class _ListingsPanel extends StatelessWidget {
  const _ListingsPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: ExpansionTileTheme(
        data: const ExpansionTileThemeData(
          iconColor: OceanBlue.primary,
          collapsedIconColor: OceanBlue.primary,
          textColor: OceanBlue.navy,
          collapsedTextColor: OceanBlue.navy,
          tilePadding: EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(),
          collapsedShape: RoundedRectangleBorder(),
        ),
        child: ListTileTheme.merge(
          titleTextStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w600),
          child: child,
        ),
      ),
    );
  }
}

class _ListingsDropdown extends StatelessWidget {
  const _ListingsDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      itemHeight: null,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.onTap,
    this.matchCount,
    this.preferenceCount = 0,
  });

  final StudentJobListing job;
  final VoidCallback onTap;
  final int? matchCount;
  final int preferenceCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: InkWell(
        onTap: onTap,
        borderRadius: OceanBlue.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      job.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: OceanBlue.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: OceanBlue.primary,
                  ),
                ],
              ),
              if (job.employerDisplayName case final name?) ...[
                const SizedBox(height: 4),
                Text(
                  name,
                  style: textTheme.titleSmall?.copyWith(color: OceanBlue.ink),
                ),
              ],
              if (job.isReferral)
                Chip(
                  label: Text(
                    const RoleAwareStrings(isEmployer: false).studentReferral,
                  ),
                ),
              const SizedBox(height: 8),
              DefaultTextStyle(
                style: textTheme.bodySmall!.copyWith(color: OceanBlue.muted),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(job.location),
                    Text(job.workType ?? 'Work type not specified'),
                    Text(job.schedule ?? 'Schedule not specified'),
                  ],
                ),
              ),
              if (job.hourlyWage case final wage?) ...[
                const SizedBox(height: 6),
                JobHourlyPay(wage: wage, color: OceanBlue.primary),
              ],
              if (job.visaRequirements.isNotEmpty) ...[
                const SizedBox(height: 6),
                JobVisaChips(
                  codes: job.visaRequirements,
                  backgroundColor: OceanBlue.background,
                  foregroundColor: OceanBlue.navy,
                ),
              ],
              if (matchCount != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: OceanBlue.selection,
                    borderRadius: OceanBlue.controlRadius,
                  ),
                  child: Text(
                    'Matches $matchCount of $preferenceCount preferences',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: OceanBlue.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                job.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: OceanBlue.muted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobDetailSection extends StatelessWidget {
  const _JobDetailSection({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: OceanBlue.surface,
      elevation: 0,
      shape: OceanBlue.cardShape,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: OceanBlue.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              content,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: OceanBlue.navy, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _TranslationMessage extends StatelessWidget {
  const _TranslationMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: OceanBlue.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: OceanBlue.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: OceanBlue.navy, height: 1.4),
          ),
          if (action != null) ...[const SizedBox(height: 4), action!],
        ],
      ),
    );
  }
}

class _ListingsState extends StatelessWidget {
  const _ListingsState({
    required this.title,
    required this.message,
    this.icon,
    this.loading = false,
  });

  final String title;
  final String message;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const CircularProgressIndicator(color: OceanBlue.primary)
              else
                Icon(icon, color: OceanBlue.primary, size: 42),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: OceanBlue.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: OceanBlue.muted, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JobApplicationDialog extends StatefulWidget {
  const _JobApplicationDialog({required this.jobTitle, required this.service});

  final String jobTitle;
  final JobApplicationService service;

  @override
  State<_JobApplicationDialog> createState() => _JobApplicationDialogState();
}

class _JobApplicationDialogState extends State<_JobApplicationDialog> {
  late final _savedCv = Future<SavedApplicationCv?>.sync(
    widget.service.loadSavedCv,
  );
  bool _shareCv = false;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SavedApplicationCv?>(
      future: _savedCv,
      builder: (context, snapshot) {
        final savedCv = snapshot.data;
        return AlertDialog(
          scrollable: true,
          backgroundColor: OceanBlue.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: OceanBlue.cardRadius,
          ),
          title: const Text('Apply for this job?'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Submit an application for "${widget.jobTitle}"?'),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Text('Checking for a saved CV. You can apply without it.')
              else if (snapshot.hasError)
                const Text(
                  'Could not load your saved CV. You can still apply without it.',
                )
              else if (savedCv != null) ...[
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Share my CV with this employer'),
                  value: _shareCv,
                  onChanged: (value) =>
                      setState(() => _shareCv = value ?? false),
                ),
                const Text(
                  'If you share your CV, this employer can keep viewing the submitted copy in application history.',
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => StudentCvPreviewScreen(cv: savedCv.cv),
                    ),
                  ),
                  child: const Text('Preview saved CV'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              key: const ValueKey('cancel-job-application'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('confirm-job-application'),
              onPressed: () =>
                  Navigator.of(context)
                      .pop((approvedCv: _shareCv ? savedCv : null)),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    );
  }
}
