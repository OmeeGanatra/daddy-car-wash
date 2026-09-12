import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';

/// M0 placeholder. Replaced by the real shell in M1.
///
/// It is not an empty screen on purpose: it reports which flavor is running
/// and whether the build is actually configured, which is the first thing
/// anyone needs to know when a build behaves oddly.
class PlaceholderHome extends StatelessWidget {
  const PlaceholderHome({required this.config, super.key});

  final DcwConfig config;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daddy Car Wash', style: context.text.displaySmall),
              const SizedBox(height: DcwSpacing.xs),
              Text(
                'Customer · ${config.flavor.displayName}',
                style: context.text.bodyLarge.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.xxxl),
              if (config.isComplete)
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: colors.success,
                      size: DcwSize.iconMd,
                    ),
                    const SizedBox(width: DcwSpacing.sm),
                    Text('Backend configured', style: context.text.bodyMedium),
                  ],
                )
              else
                DcwErrorState(
                  title: 'Build is not configured',
                  message: 'Missing: ${config.missingKeys.join(', ')}',
                  onRetry: () {},
                  retryLabel: 'See README',
                ),
            ],
          ),
        ),
      ),
    );
  }
}
