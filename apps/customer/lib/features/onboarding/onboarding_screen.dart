import 'dart:async';

import 'package:customer/router/app_router.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the app is, before it asks for a phone number.
///
/// Five screens, skippable, shown once. Asking someone to hand over their
/// number before they know what the product does is how a funnel loses people
/// at step zero.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  /// The slides, in this reader's language.
  ///
  /// A method rather than a static const: every field on a slide is a
  /// sentence, and a static field cannot know which language to hold.
  static List<_Slide> _pagesFor(AppStrings s) => [
    _Slide(
      icon: Icons.home_outlined,
      title: s.onboardTitle1,
      body: s.onboardBody1,
    ),
    _Slide(
      icon: Icons.schedule_rounded,
      title: s.onboardTitle2,
      body: s.onboardBody2,
    ),
    _Slide(
      icon: Icons.my_location_rounded,
      title: s.onboardTitle3,
      body: s.onboardBody3,
    ),
    _Slide(
      icon: Icons.photo_camera_outlined,
      title: s.onboardTitle4,
      body: s.onboardBody4,
    ),
    _Slide(
      icon: Icons.account_balance_wallet_outlined,
      title: s.onboardTitle5,
      body: s.onboardBody5Full,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => unawaited(
    ref.read(hasSeenOnboardingProvider.notifier).markSeen(),
  );

  /// How many slides there are. Independent of language, so the paging
  /// logic does not need a catalogue to know where the end is.
  static const _pageCount = 5;

  void _next() {
    if (_page == _pageCount - 1) {
      _finish();
      return;
    }
    unawaited(
      _controller.nextPage(
        duration: DcwMotion.respecting(context, DcwMotion.quick),
        curve: DcwMotion.enter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final pages = _pagesFor(s);
    final isLast = _page == _pageCount - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(DcwSpacing.sm),
                child: DcwButton(
                  label: s.onboardSkip,
                  onPressed: _finish,
                  variant: DcwButtonVariant.ghost,
                  size: DcwButtonSize.sm,
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) => pages[index],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: DcwMotion.respecting(context, DcwMotion.quick),
                    margin: const EdgeInsets.symmetric(
                      horizontal: DcwSpacing.xs,
                    ),
                    width: i == _page ? DcwSpacing.xxl : DcwSpacing.sm,
                    height: DcwSpacing.sm,
                    decoration: BoxDecoration(
                      color: i == _page ? colors.accent : colors.border,
                      borderRadius: DcwRadius.allPill,
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(DcwSpacing.xxl),
              child: DcwButton(
                label: isLast ? s.onboardStart : s.onboardNext,
                onPressed: _next,
                size: DcwButtonSize.lg,
                isFullWidth: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DcwSpacing.xxxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              borderRadius: DcwRadius.allXl,
            ),
            child: Icon(icon, size: 56, color: colors.accent),
          ),
          const SizedBox(height: DcwSpacing.xxxl),
          Text(
            title,
            style: context.text.headingLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DcwSpacing.md),
          Text(
            body,
            style: context.text.bodyLarge.copyWith(color: colors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
