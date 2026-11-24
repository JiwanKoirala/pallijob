enum CommunityCategory {
  jobsExperiences('jobs_experiences', 'Jobs & Experiences'),
  koreanLife('korean_life', 'Korean Life'),
  languageHelp('language_help', 'Language Help'),
  visaWorkQuestions('visa_work_questions', 'Visa & Work Questions'),
  general('general', 'General');

  const CommunityCategory(this.id, this.label);

  final String id;
  final String label;
}

const communityTitleLimit = 120;
const communityBodyLimit = 2000;
const communityCommentLimit = 1000;

String? validateCommunityText(String? value, String label, int limit) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter a ${label.toLowerCase()}.';
  if (text.runes.length > limit) {
    return '$label must be $limit characters or fewer.';
  }
  return null;
}

class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.authorUid,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String authorUid;
  final CommunityCategory category;
  final String title;
  final String body;
  final DateTime createdAt;

  String authorLabel(String viewerUid) =>
      authorUid == viewerUid ? 'You' : 'Student';
}

class CommunityComment {
  const CommunityComment({
    required this.id,
    required this.authorUid,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String authorUid;
  final String body;
  final DateTime createdAt;

  String authorLabel(String viewerUid) =>
      authorUid == viewerUid ? 'You' : 'Student';
}

const communityReportNoteLimit = 300;

enum CommunityReportReason {
  harassment('harassment', 'Harassment'),
  spam('spam', 'Spam'),
  scam('scam', 'Scam'),
  misinformation('misinformation', 'Misinformation'),
  personalInformation('personal_information', 'Personal information'),
  other('other', 'Other');

  const CommunityReportReason(this.id, this.label);

  final String id;
  final String label;
}
