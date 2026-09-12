import 'dart:async';

import 'package:customer/router/app_router.dart';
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

  static const _pages = [
    _Slide(
      icon: Icons.home_outlined,
      title: 'We come to your car',
      body:
          'No queues, no drive to a wash centre. '
          'Book at your address and stay where you are.',
    ),
    _Slide(
      icon: Icons.schedule_rounded,
      title: 'Pick a time that suits',
      body:
          'Choose a slot up to a week ahead. '
          'We tell you exactly who is coming, and when.',
    ),
    _Slide(
      icon: Icons.my_location_rounded,
      title: 'Watch them arrive',
      body:
          'Follow your washer on the map, '
          'with a live estimate of when they will reach you.',
    ),
    _Slide(
      icon: Icons.photo_camera_outlined,
      title: 'See the difference',
      body:
          'Every wash is documented with before and after photos, '
          'from four angles.',
    ),
    _Slide(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Pay how you like',
      body:
          'UPI, card or cash when the job is done. '
          'A GST invoice either way.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => ref.read(hasSeenOnboardingProvider.notifier).markSeen();

  void _next() {
    if (_page == _pages.length - 1) {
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
    final colors = context.colors;
    final isLast = _page == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(DcwSpacing.sm),
                child: DcwButton(
                  label: 'Skip',
                  onPressed: _finish,
                  variant: DcwButtonVariant.ghost,
                  size: DcwButtonSize.sm,
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) => _pages[index],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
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
                label: isLast ? 'Get started' : 'Next',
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
