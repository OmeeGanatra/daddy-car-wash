import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Adds an address.
///
/// Serviceability is checked against the server before the address can be
/// saved. Zone polygons are never shipped to the client — a patched one could
/// otherwise decide for itself that it is in range. See D013's sibling,
/// zone_for_point.
///
/// Map pin selection and Places autocomplete arrive with the booking funnel in
/// M2, once a restricted Maps key exists. Until then coordinates come from the
/// pincode centroid, which is enough to resolve a zone.
class AddAddressScreen extends ConsumerStatefulWidget {
  const AddAddressScreen({super.key});

  @override
  ConsumerState<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  final _label = TextEditingController(text: 'Home');
  final _line1 = TextEditingController();
  final _line2 = TextEditingController();
  final _landmark = TextEditingController();
  final _pincode = TextEditingController();
  final _parking = TextEditingController();

  bool _isSaving = false;
  String? _line1Error;
  String? _pincodeError;
  String? _generalError;
  ServiceableZone? _resolvedZone;
  bool _checkedServiceability = false;

  @override
  void dispose() {
    for (final c in [_label, _line1, _line2, _landmark, _pincode, _parking]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Approximate coordinates for a Mumbai pincode.
  ///
  /// A stand-in until map selection lands. Good enough to resolve a zone,
  /// which is what the funnel needs it for; the washer navigates by the
  /// written address and landmark.
  LatLng? _coordinatesFor(String pincode) => switch (pincode) {
    '400080' ||
    '400081' ||
    '400078' => const LatLng(latitude: 19.18, longitude: 72.96),
    '400076' ||
    '400053' ||
    '400059' => const LatLng(latitude: 19.12, longitude: 72.87),
    '400005' ||
    '400001' ||
    '400050' => const LatLng(latitude: 18.94, longitude: 72.82),
    _ => null,
  };

  Future<void> _checkServiceability() async {
    final s = AppStrings.of(context);
    final pincode = Validators.pincode(_pincode.text);
    if (pincode.isErr) {
      setState(() {
        _pincodeError = s.addAddressPincodeInvalid;
        _checkedServiceability = false;
      });
      return;
    }

    final point = _coordinatesFor(pincode.valueOrNull!);
    if (point == null) {
      setState(() {
        _pincodeError = null;
        _resolvedZone = null;
        _checkedServiceability = true;
      });
      return;
    }

    final result = await ref.read(addressRepositoryProvider).zoneFor(point);
    if (!mounted) return;

    setState(() {
      _pincodeError = null;
      _checkedServiceability = true;
      _resolvedZone = result.valueOrNull;
    });
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final pincode = Validators.pincode(_pincode.text);

    setState(() {
      _line1Error = _line1.text.trim().isEmpty ? s.addAddressRequired : null;
      _pincodeError = pincode.isErr ? s.addAddressPincodeInvalid : null;
      _generalError = null;
    });
    if (_line1Error != null || pincode.isErr) return;

    if (!_checkedServiceability) await _checkServiceability();
    if (!mounted) return;

    if (_resolvedZone == null) {
      setState(
        () => _generalError =
            'We do not wash here yet. '
            'We will let you know when we do.',
      );
      return;
    }

    final point = _coordinatesFor(pincode.valueOrNull!)!;
    setState(() => _isSaving = true);

    final result = await ref
        .read(addressRepositoryProvider)
        .create(
          Address(
            // Assigned by the database.
            id: '',
            userId: '',
            label: _label.text.trim().isEmpty ? null : _label.text.trim(),
            line1: _line1.text.trim(),
            line2: _line2.text.trim().isEmpty ? null : _line2.text.trim(),
            landmark: _landmark.text.trim().isEmpty
                ? null
                : _landmark.text.trim(),
            city: 'Mumbai',
            state: 'Maharashtra',
            pincode: pincode.valueOrNull!,
            location: point,
            parkingNotes: _parking.text.trim().isEmpty
                ? null
                : _parking.text.trim(),
          ),
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.fold(
      (_) {
        ref.invalidate(myAddressesProvider);
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.addresses);
        }
      },
      (failure) => setState(
        () => _generalError = failure.code.startsWith('network')
            ? s.commonOffline
            : s.addAddressSaveFailed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(s.addressesAdd)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(DcwSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DcwTextField(
                      label: s.addAddressLabel,
                      controller: _label,
                      hint: 'Home',
                      textInputAction: TextInputAction.next,
                    ),
                    DcwTextField(
                      label: s.addAddressLine1,
                      controller: _line1,
                      hint: '12 Hill Road',
                      textInputAction: TextInputAction.next,
                      errorText: _line1Error,
                      autofillHints: const [AutofillHints.streetAddressLine1],
                    ),
                    DcwTextField(
                      label: s.addAddressArea,
                      controller: _line2,
                      hint: s.addAddressAreaHint,
                      textInputAction: TextInputAction.next,
                    ),
                    DcwTextField(
                      label: s.addAddressLandmark,
                      controller: _landmark,
                      hint: s.addAddressLandmarkHint,
                      textInputAction: TextInputAction.next,
                      helperText: s.addAddressLandmarkHelper,
                    ),
                    DcwTextField(
                      label: s.addAddressPincode,
                      controller: _pincode,
                      hint: '400050',
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      errorText: _pincodeError,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      autofillHints: const [AutofillHints.postalCode],
                      onChanged: (_) =>
                          setState(() => _checkedServiceability = false),
                      onSubmitted: (_) => _checkServiceability(),
                    ),
                    if (_checkedServiceability)
                      _ServiceabilityBanner(
                        zone: _resolvedZone,
                      ),
                    const SizedBox(height: DcwSpacing.md),
                    DcwTextField(
                      label: s.addAddressParking,
                      controller: _parking,
                      hint: s.addAddressParkingHint,
                      maxLines: 2,
                      helperText: s.addAddressParkingHelper,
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
            Padding(
              padding: const EdgeInsets.all(DcwSpacing.xxl),
              child: DcwButton(
                label: s.addAddressSave,
                onPressed: _save,
                size: DcwButtonSize.lg,
                isFullWidth: true,
                isLoading: _isSaving,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tells the customer whether we operate where they live, before they finish
/// typing rather than after they try to book.
class _ServiceabilityBanner extends StatelessWidget {
  const _ServiceabilityBanner({required this.zone});

  final ServiceableZone? zone;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;
    final isServiceable = zone != null;

    return Container(
      margin: const EdgeInsets.only(top: DcwSpacing.xs),
      padding: const EdgeInsets.all(DcwSpacing.md),
      decoration: BoxDecoration(
        color: isServiceable ? colors.onSuccess : colors.onWarning,
        borderRadius: DcwRadius.allMd,
      ),
      child: Row(
        children: [
          Icon(
            isServiceable
                ? Icons.check_circle_rounded
                : Icons.info_outline_rounded,
            size: DcwSize.iconMd,
            color: isServiceable ? colors.success : colors.warning,
          ),
          const SizedBox(width: DcwSpacing.sm),
          Expanded(
            child: Text(
              isServiceable
                  ? s.addAddressServed(zone!.name)
                  : 'We do not wash here yet. '
                        'Save it anyway and we will tell you when we do.',
              style: context.text.bodySmall.copyWith(
                color: isServiceable ? colors.success : colors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
