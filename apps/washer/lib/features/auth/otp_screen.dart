import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Step two: the code.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify(String code) async {
    final ok = await ref.read(authControllerProvider.notifier).verifyCode(code);
    if (!ok && mounted) {
      // Clearing on failure saves the user deleting six digits by hand.
      _controller.clear();
    }
  }

  Future<void> _resend() async {
    final phone = ref.read(authControllerProvider).phone;
    if (phone == null) return;
    await ref.read(authControllerProvider.notifier).sendCode(phone);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = ref.watch(authControllerProvider);
    final controller = ref.read(authControllerProvider.notifier);

    final errorText = switch (state.failure) {
      final AuthFailure a when a.code == 'auth.otp_invalid' =>
        'That code is not right. '
            '${controller.remainingAttempts} attempts left.',
      final AuthFailure a when a.code == 'auth.otp_expired' =>
        'That code has expired. Request a new one.',
      final AuthFailure a when a.code == 'auth.rate_limited' =>
        a.retryAfter == null
            ? 'Please wait before requesting another code.'
            : 'Another code in ${a.retryAfter!.inSeconds}s.',
      final DcwFailure f when f.code.startsWith('network') =>
        'No connection. Check your network.',
      _ => null,
    };

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            controller.changeNumber();
            context.pop();
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter the code', style: context.text.headingLarge),
              const SizedBox(height: DcwSpacing.sm),
              Text(
                'Sent to ${state.phone ?? 'your number'}.',
                style: context.text.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: DcwSpacing.xxxl),
              DcwOtpField(
                controller: _controller,
                errorText: errorText,
                enabled: !state.isBusy,
                onCompleted: _verify,
                onChanged: (_) {
                  if (state.failure != null) controller.dismissError();
                },
              ),
              const SizedBox(height: DcwSpacing.lg),
              Align(
                child: DcwButton(
                  label: 'Resend code',
                  onPressed: state.isBusy ? null : _resend,
                  variant: DcwButtonVariant.ghost,
                  size: DcwButtonSize.sm,
                ),
              ),
              const Spacer(),
              if (state.isBusy)
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }
}
