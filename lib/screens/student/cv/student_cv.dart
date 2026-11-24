enum StudentCvSection {
  summary('About Me', '자기소개', 600),
  education('Education', '학력', 300),
  experience('Work Experience', '경력 및 활동', 1000),
  skillsAndLanguages('Skills & Languages', '기술 및 언어', 400);

  const StudentCvSection(this.label, this.koreanLabel, this.limit);

  final String label;
  final String koreanLabel;
  final int limit;

  String? validate(String value) => value.trim().runes.length > limit
      ? '$label must be $limit characters or fewer.'
      : null;
}

class StudentCv {
  StudentCv(Map<StudentCvSection, String> values)
    : sections = Map.unmodifiable({
        for (final entry in values.entries)
          if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
      }) {
    if (sections.isEmpty ||
        sections.entries.any(
          (entry) => entry.key.validate(entry.value) != null,
        )) {
      throw const FormatException('Invalid CV content.');
    }
  }

  factory StudentCv.fromMap(Map<String, dynamic> data) {
    if (data['schemaVersion'] is! int || data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported CV version.');
    }
    final sections = <StudentCvSection, String>{};
    for (final section in StudentCvSection.values) {
      if (!data.containsKey(section.name)) continue;
      final value = data[section.name];
      if (value is! String || value.isEmpty || value != value.trim()) {
        throw const FormatException('Invalid CV section.');
      }
      sections[section] = value;
    }
    if (data.length != sections.length + 1) {
      throw const FormatException('Unexpected CV fields.');
    }
    return StudentCv(sections);
  }

  static StudentCv? tryDecode(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    try {
      return StudentCv.fromMap(value);
    } on FormatException {
      return null;
    }
  }

  final Map<StudentCvSection, String> sections;

  Map<String, dynamic> toMap() => {
    'schemaVersion': 1,
    for (final entry in sections.entries) entry.key.name: entry.value,
  };
}
