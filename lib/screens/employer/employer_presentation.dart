import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';

AppBar employerAppBar(
  BuildContext context,
  String title, {
  String backTooltip = '뒤로',
  IconData? brandIcon,
  Widget? brand,
  List<Widget>? actions,
}) => AppBar(
  automaticallyImplyLeading: false,
  leading: Navigator.canPop(context)
      ? IconButton(
          tooltip: backTooltip,
          onPressed: () => Navigator.maybePop(context),
          icon: const BackButtonIcon(),
        )
      : null,
  title:
      brand ??
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (brandIcon != null) ...[
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: OceanBlue.primary,
                  borderRadius: OceanBlue.controlRadius,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(brandIcon, color: OceanBlue.surface, size: 20),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
  foregroundColor: OceanBlue.navy,
  backgroundColor: OceanBlue.surface,
  surfaceTintColor: Colors.transparent,
  actions: actions,
);

InputDecoration employerField(
  String label, {
  required IconData icon,
  String? helper,
  String? hint,
  bool multiline = false,
}) => InputDecoration(
  labelText: label,
  helperText: helper,
  hintText: hint,
  prefixIcon: Icon(icon, color: OceanBlue.primary),
  alignLabelWithHint: multiline,
  errorMaxLines: 8,
  helperMaxLines: 4,
  filled: true,
  fillColor: OceanBlue.surface,
  border: const OutlineInputBorder(borderRadius: OceanBlue.controlRadius),
  enabledBorder: const OutlineInputBorder(
    borderRadius: OceanBlue.controlRadius,
    borderSide: BorderSide(color: OceanBlue.border),
  ),
  focusedBorder: const OutlineInputBorder(
    borderRadius: OceanBlue.controlRadius,
    borderSide: BorderSide(color: OceanBlue.primary, width: 1.5),
  ),
);

class EmployerFormIntro extends StatelessWidget {
  const EmployerFormIntro({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: OceanBlue.surface,
    elevation: 0,
    shape: OceanBlue.cardShape,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: OceanBlue.primary),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: OceanBlue.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: OceanBlue.muted, height: 1.45),
          ),
        ],
      ),
    ),
  );
}

class EmployerFormHeading extends StatelessWidget {
  const EmployerFormHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: OceanBlue.navy, fontWeight: FontWeight.w700),
    ),
  );
}
