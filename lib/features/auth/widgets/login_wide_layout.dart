import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

class WideLoginLayout extends StatelessWidget {
  const WideLoginLayout({super.key, required this.hero, required this.sheet});

  final Widget hero;
  final Widget sheet;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(flex: 5, child: hero),
        Expanded(
          flex: 6,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: sheet,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
