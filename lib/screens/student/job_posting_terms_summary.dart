import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';

class JobHourlyPay extends StatelessWidget {
  const JobHourlyPay({
    super.key,
    required this.wage,
    this.isEmployer = false,
    this.color = OceanBlue.primary,
  });

  final int wage;
  final bool isEmployer;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final amount = MaterialLocalizations.of(context).formatDecimal(wage);
    return Text(
      isEmployer ? '시급 $amount원' : '₩$amount/hr',
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(color: color, fontWeight: FontWeight.w700),
    );
  }
}

class JobVisaChips extends StatelessWidget {
  const JobVisaChips({
    super.key,
    required this.codes,
    this.backgroundColor = OceanBlue.selection,
    this.foregroundColor = OceanBlue.navy,
  });

  final List<String> codes;
  final Color backgroundColor;
  final Color foregroundColor;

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
                color: backgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  code,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foregroundColor,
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
