import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Step three: the name, for someone who has authenticated but not registered.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isSaving = false;
  String? _nameError;
  String? _generalError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final name = Validators.fullName(_nameController.text);
    if (name.isErr) {
      setState(() => _nameError = s.profileNameRequired);
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      // Tapping Continue must never appear to do nothing. If the session has
      // gone, say so rather than leaving the user pressing a dead button.
      setState(
        () => _generalError = s.profileSessionExpired,
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _nameError = null;
      _generalError = null;
    });

    final result = await ref
        .read(profileRepositoryProvider)
        .create(
          firebaseUid: user.uid,
          phone: user.phone,
          fullName: name.valueOrNull!,
          role: UserRole.customer,
          email: _emailController.text.trim().isEmpty
              ? null
              : _emailController.text.trim(),
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.fold(
      // The router moves us on once the profile provider re-reads.
      (_) => ref.invalidate(myProfileProvider),
      (failure) => setState(
        () => _generalError = failure.code.startsWith('network')
            ? s.commonOffline
            : s.profileSaveFailed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    // Watched, not merely read in _save: a cold read of a StreamProvider
    // returns loading, and the screen would then treat a live session as
    // absent. Watching also means the screen reacts if the session goes away.
    ref.watch(authStateProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(DcwSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: DcwSpacing.huge),
                      Text(s.profileTitle, style: context.text.headingLarge),
                      const SizedBox(height: DcwSpacing.sm),
                      Text(
                        s.profileSubtitle,
                        style: context.text.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: DcwSpacing.xxxl),
                      DcwTextField(
                        label: s.profileNameLabel,
                        controller: _nameController,
                        hint: s.profileNameHint,
                        autofocus: true,
                        textInputAction: TextInputAction.next,
                        errorText: _nameError,
                        autofillHints: const [AutofillHints.name],
                      ),
                      DcwTextField(
                        label: s.profileEmailLabel,
                        controller: _emailController,
                        hint: 'asha@example.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        helperText: s.profileEmailHelper,
                        autofillHints: const [AutofillHints.email],
                        onSubmitted: (_) => _save(),
                      ),
                      if (_generalError != null) ...[
                        const SizedBox(height: DcwSpacing.sm),
                        Text(
                          _generalError!,
                          style: context.text.bodySmall.copyWith(
                            color: colors.danger,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              DcwButton(
                label: s.commonContinue,
                onPressed: _save,
                size: DcwButtonSize.lg,
                isFullWidth: true,
                isLoading: _isSaving,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
