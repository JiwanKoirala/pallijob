import 'package:flutter/material.dart';
import 'package:pallijob/screens/job_posting_terms.dart';

class JobPostingTermsFields extends StatelessWidget {
  const JobPostingTermsFields({
    super.key,
    required this.wageController,
    required this.visas,
    required this.onVisaChanged,
    required this.enabled,
  });

  final TextEditingController wageController;
  final Set<String> visas;
  final void Function(String code, bool selected) onVisaChanged;
  final bool enabled;

  static int? parseWage(String text) {
    final value = text.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return null;
    return readJobHourlyWage(int.tryParse(value));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          key: const ValueKey('job-hourly-wage'),
          controller: wageController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: '시급 (원)',
            helperText: '선택 입력',
            errorMaxLines: 2,
            prefixIcon: Icon(Icons.payments_outlined),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return null;
            return parseWage(value) == null
                ? '시급은 1원부터 1,000,000원까지 정수로 입력해 주세요.'
                : null;
          },
        ),
        const SizedBox(height: 16),
        Text('지원 가능 비자 유형', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final code in jobVisaCodes)
              FilterChip(
                label: Text(code),
                selected: visas.contains(code),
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
