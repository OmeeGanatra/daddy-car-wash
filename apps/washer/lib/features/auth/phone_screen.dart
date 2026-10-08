import 'dart:async';

import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:washer/features/account/account_actions.dart';
import 'package:washer/router/routes.dart';
import 'package:washer/src/l10n/app_strings.dart';

/// Step one: the phone number.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _controller = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _localError = null);
    final sent = await ref
        .read(authControllerProvider.notifier)
        .sendCode(_controller.text);
    if (sent && mounted) {
      unawaited(context.push(Routes.otp));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final state = ref.watch(authControllerProvider);
    final failure = state.failure;

    // A rate-limit refusal says when, not just no.
    final errorText = switch (failure) {
      final ValidationFailure v when v.field == 'phone' => s.authPhoneInvalid,
      final AuthFailure a when a.code == 'auth.rate_limited' =>
        a.retryAfter == null
            ? s.authPhoneRateLimited
            : s.authPhoneRateLimitedIn(a.retryAfter!.inSeconds),
      final DcwFailure f when f.code.startsWith('network') => s.commonOffline,
      _ => _localError,
    };

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Scrolls rather than overflows: at 200% text scale a fixed
              // Column with a Spacer cannot fit, and the CTA must stay
              // reachable regardless.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: DcwSpacing.huge),
                      Text(
                        s.authPhoneTitle,
                        style: context.text.headingLarge,
                      ),
                      const SizedBox(height: DcwSpacing.sm),
                      Text(
                        s.authPhoneSubtitle,
                        style: context.text.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: DcwSpacing.xxxl),
                      DcwTextField(
                        label: s.authPhoneLabel,
                        controller: _controller,
                        hint: '98765 43210',
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        autofocus: true,
                        maxLength: 13,
                        errorText: errorText,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp('[0-9+ -]')),
                        ],
                        prefix: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: DcwSpacing.lg,
                            vertical: DcwSpacing.md,
                          ),
                          child: Text('+91', style: context.text.bodyLarge),
                        ),
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ),
                ),
              ),
              DcwButton(
                label: s.authPhoneSend,
                onPressed: _submit,
                size: DcwButtonSize.lg,
                isFullWidth: true,
                isLoading: state.isBusy,
              ),
              const SizedBox(height: DcwSpacing.lg),
              Text(
                s.authPhoneTerms,
                style: context.text.labelSmall.copyWith(
                  color: colors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => openPage(DcwLinks.partnerTerms),
                    child: Text(s.accountTerms),
                  ),
                  TextButton(
                    onPressed: () => openPage(DcwLinks.privacy),
                    child: Text(s.accountPrivacy),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
