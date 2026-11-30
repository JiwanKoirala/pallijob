import 'package:flutter/material.dart';
import 'package:pallijob/theme/ocean_blue.dart';

/// A quiet desktop background and readable content width for secondary pages.
class OceanPageFrame extends StatelessWidget {
  const OceanPageFrame({super.key, required this.child, this.maxWidth = 800});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 768;
      return SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: wide
                ? const RadialGradient(
                    center: Alignment.topLeft,
                    radius: 1.25,
                    colors: [OceanBlue.selection, OceanBlue.background],
                  )
                : null,
          ),
          child: Center(
            child: SizedBox(
              width: wide ? maxWidth : double.infinity,
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

extension OceanPageLayout on Widget {
  Widget withOceanPageFrame() => OceanPageFrame(child: this);
}
