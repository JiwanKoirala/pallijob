import 'package:flutter/material.dart';

/// Centralized artwork for the PalliJob brand across Flutter surfaces.
abstract final class PalliJobBrandAssets {
  static const mark = 'assets/branding/pallijob_mark.webp';
  static const wordmark = 'assets/branding/pallijob_wordmark.webp';
}

class PalliJobBrandMark extends StatelessWidget {
  const PalliJobBrandMark({super.key, this.size = 44, this.label = 'PalliJob'});

  final double size;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: ExcludeSemantics(
      child: Image.asset(
        PalliJobBrandAssets.mark,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    ),
  );
}

class PalliJobWordmark extends StatelessWidget {
  const PalliJobWordmark({
    super.key,
    this.height = 40,
    this.maxWidth = 220,
    this.label = 'PalliJob',
  });

  final double height;
  final double maxWidth;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: height),
        child: Image.asset(
          PalliJobBrandAssets.wordmark,
          height: height,
          fit: BoxFit.contain,
          alignment: AlignmentDirectional.centerStart,
          filterQuality: FilterQuality.high,
        ),
      ),
    ),
  );
}

class PalliJobSplash extends StatelessWidget {
  const PalliJobSplash({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFEFF6FF),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PalliJobBrandMark(size: 116),
            const SizedBox(height: 20),
            const PalliJobWordmark(height: 42, maxWidth: 250),
            const SizedBox(height: 28),
            const CircularProgressIndicator(semanticsLabel: 'Loading PalliJob'),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: const Color(0xFF475569)),
            ),
          ],
        ),
      ),
    ),
  );
}
