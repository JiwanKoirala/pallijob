import 'package:flutter/material.dart';
import 'package:pallijob/l10n/role_aware_strings.dart';
import 'package:pallijob/screens/job_posting_terms.dart';
import 'package:pallijob/theme/ocean_blue.dart';

import 'employer_presentation.dart';

class JobPostingTermsFields extends StatelessWidget {
  const JobPostingTermsFields({
    super.key,
    required this.wageController,
    required this.visas,
    required this.onVisaChanged,
    required this.enabled,
    this.isEmployer = true,
    this.wageRequired = false,
  });

  final TextEditingController wageController;
  final Set<String> visas;
  final void Function(String code, bool selected) onVisaChanged;
  final bool enabled;
  final bool isEmployer;
  final bool wageRequired;

  static int? parseWage(String text) {
    final value = text.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    return readJobHourlyWage(int.tryParse(value));
  }

  @override
  Widget build(BuildContext context) {
    final text = RoleAwareStrings(isEmployer: isEmployer).text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          key: const ValueKey('job-hourly-wage'),
          controller: wageController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          decoration: employerField(
            text(english: 'Hourly pay (KRW)', korean: '시급 (원)'),
            helper: wageRequired
                ? null
                : text(english: 'Optional', korean: '선택 입력'),
            icon: Icons.payments_outlined,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return wageRequired
                  ? text(
                      english: 'Enter the hourly pay.',
                      korean: '시급을 입력해 주세요.',
                    )
                  : null;
            }
            return parseWage(value) == null
                ? text(
                    english: 'Enter a whole number from 1 to 1,000,000 KRW.',
                    korean: '시급은 1원부터 1,000,000원까지 정수로 입력해 주세요.',
                  )
                : null;
          },
        ),
        const SizedBox(height: 16),
        EmployerFormHeading(
          text(english: 'Eligible visa types', korean: '지원 가능 비자 유형'),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final code in jobVisaCodes)
              FilterChip(
                label: Text(code),
                selected: visas.contains(code),
                selectedColor: OceanBlue.selection,
                backgroundColor: OceanBlue.surface,
                side: const BorderSide(color: OceanBlue.border),
                labelStyle: const TextStyle(color: OceanBlue.navy),
                onSelected: enabled
                    ? (selected) => onVisaChanged(code, selected)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}
