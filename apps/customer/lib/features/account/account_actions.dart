import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens one of the website's pages inside the app, so reading the terms does
/// not leave it.
Future<void> openPage(Uri page) =>
    launchUrl(page, mode: LaunchMode.inAppBrowserView);

/// Deletes the account, after saying exactly what that does.
///
/// Required of every app people sign up to (App Store guideline 5.1.1(v)) and
/// by the DPDP Act. The server does the work and refuses while a wash is under
/// way; on success there is nobody left to be signed in as, so this signs out
/// and the router takes the app back to the start. See DECISIONS.md D155.
class DeleteAccountButton extends ConsumerStatefulWidget {
  const DeleteAccountButton({super.key});

  @override
  ConsumerState<DeleteAccountButton> createState() =>
      _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends ConsumerState<DeleteAccountButton> {
  bool _busy = false;

  Future<void> _delete() async {
    final s = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.accountDeleteTitle),
        content: Text(s.accountDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.accountDeleteKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.danger,
            ),
            child: Text(s.accountDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final result = await ref.read(profileRepositoryProvider).deleteMine();
    if (!mounted) return;
    if (result.isOk) {
      await ref.read(authServiceProvider).signOut();
      return;
    }
    setState(() => _busy = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(s.accountDeleteFailed)));
  }

  @override
  Widget build(BuildContext context) => DcwButton(
    label: AppStrings.of(context).accountDelete,
    icon: Icons.delete_outline_rounded,
    variant: DcwButtonVariant.destructive,
    onPressed: _busy ? null : _delete,
    isLoading: _busy,
    isFullWidth: true,
  );
}
