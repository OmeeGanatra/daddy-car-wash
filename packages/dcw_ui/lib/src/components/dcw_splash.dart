import 'package:dcw_ui/src/theme/dcw_theme.dart';
import 'package:dcw_ui/src/tokens/dcw_spacing.dart';
import 'package:flutter/material.dart';

/// Shown while the session is still resolving.
///
/// Exists so a returning user is never flashed through a sign-in or sign-up
/// screen they finished months ago — which is what happens when "still
/// loading" is treated as "not signed in".
class DcwSplash extends StatelessWidget {
  const DcwSplash({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.brand,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              // dcw-lint-ignore: dcw_no_copy_in_screens — the brand name is
              // the same word in every language; translating it would name a
              // different company.
              'Daddy Car Wash',
              style: context.text.headingLarge.copyWith(color: colors.onBrand),
            ),
            const SizedBox(height: DcwSpacing.xxl),
            SizedBox(
              width: DcwSize.iconLg,
              height: DcwSize.iconLg,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
