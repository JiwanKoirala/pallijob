import 'package:flutter/material.dart';

class JobHourlyPay extends StatelessWidget {
  const JobHourlyPay({super.key, required this.wage, this.isEmployer = false});

  final int wage;
  final bool isEmployer;

  @override
  Widget build(BuildContext context) {
    final amount = MaterialLocalizations.of(context).formatDecimal(wage);
    return Text(
      isEmployer ? '시급 $amount원' : '₩$amount/hr',
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: const Color(0xFF247545),
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class JobVisaChips extends StatelessWidget {
  const JobVisaChips({super.key, required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Employer-declared visa requirements',
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final code in codes)
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFEAF4ED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  code,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF173B27),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
