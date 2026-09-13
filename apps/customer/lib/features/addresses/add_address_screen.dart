import 'dart:async';

import 'package:customer/features/map/map_picker.dart';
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

/// The only city we serve, stamped on every address saved here.
///
/// Values written to a database row, not copy: `zones` is what actually
/// decides serviceability, and when a second city opens these come from the
/// picked point rather than from a constant.
// dcw-lint-ignore: dcw_no_copy_in_screens — a stored value, never read back
// to a customer as a sentence.
const _launchCity = 'Mumbai';

// dcw-lint-ignore: dcw_no_copy_in_screens — stored beside [_launchCity], and
// for the same reason.
const _launchState = 'Maharashtra';

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  final _label = TextEditingController();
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

  /// Where the customer put the pin, when this build has a map.
  LatLng? _pickedPoint;

  @override
  void dispose() {
    for (final c in [_label, _line1, _line2, _landmark, _pincode, _parking]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Roughly the middle of the city.
  ///
  /// Only used to open the map somewhere recognisable when we know nothing
  /// else about where this person is.
  static const _cityCentre = LatLng(latitude: 19.0760, longitude: 72.8777);

  /// Approximate coordinates for a Mumbai pincode.
  ///
  /// The fallback for a build with no map token, and nothing more. A pincode
  /// centroid is fine for deciding which zone somebody is in and useless for
  /// telling a washer which gate to stand at — which is why the map picker,
  /// when there is one, is the only way to set the point.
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

  /// Where to open the map.
  ///
  /// Best guess first: where they are standing, then an address they already
  /// use, then the middle of the city. `current` never prompts — the picker's
  /// own button is where asking for location makes sense.
  Future<LatLng> _startPoint() async {
    final here = await ref.read(locationSourceProvider).current();
    if (here != null) return here;
    try {
      // Awaited rather than read off the provider's current value: nothing on
      // this screen subscribes to the list, so that value is still loading.
      final existing = await ref.read(myAddressesProvider.future);
      if (existing.isNotEmpty) return existing.first.location;
    }
    // An address list we cannot read is not a reason to refuse a map.
    // ignore: avoid_catches_without_on_clauses
    catch (_) {}
    return _cityCentre;
  }

  /// Opens the map, and remembers where the pin ended up.
  Future<void> _pickOnMap(LocationPicker pick) async {
    final start = _pickedPoint ?? await _startPoint();
    if (!mounted) return;
    final picked = await pick(context, start);
    if (picked == null || !mounted) return;

    setState(() {
      _pickedPoint = picked;
      _checkedServiceability = true;
    });

    final zone = await ref.read(addressRepositoryProvider).zoneFor(picked);
    if (!mounted) return;
    setState(() => _resolvedZone = zone.valueOrNull);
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

    // With a map, the pin is the address. Without one, the pincode centroid
    // is the best this build can do.
    final hasMap = ref.read(locationPickerProvider) != null;
    if (hasMap && _pickedPoint == null) {
      setState(() => _generalError = s.addAddressNeedsSpot);
      return;
    }

    if (!_checkedServiceability) await _checkServiceability();
    if (!mounted) return;

    if (_resolvedZone == null) {
      setState(() => _generalError = s.addAddressNotServed);
      return;
    }

    final point = _pickedPoint ?? _coordinatesFor(pincode.valueOrNull!)!;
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
            city: _launchCity,
            state: _launchState,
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
                      hint: s.addAddressLabelHint,
                      textInputAction: TextInputAction.next,
                    ),
                    DcwTextField(
                      label: s.addAddressLine1,
                      controller: _line1,
                      hint: s.addAddressLine1Hint,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Beside Save rather than buried in the form. The pin is
                  // required when there is a map, and a required control you
                  // have to go looking for is a form people abandon.
                  if (ref.watch(locationPickerProvider) case final pick?) ...[
                    DcwButton(
                      label: _pickedPoint == null
                          ? s.addAddressSetOnMap
                          : s.addAddressSpotSet,
                      icon: _pickedPoint == null
                          ? Icons.map_outlined
                          : Icons.check_rounded,
                      variant: _pickedPoint == null
                          ? DcwButtonVariant.secondary
                          : DcwButtonVariant.ghost,
                      onPressed: () => unawaited(_pickOnMap(pick)),
                      isFullWidth: true,
                    ),
                    const SizedBox(height: DcwSpacing.sm),
                  ],
                  DcwButton(
                    label: s.addAddressSave,
                    onPressed: _save,
                    size: DcwButtonSize.lg,
                    isFullWidth: true,
                    isLoading: _isSaving,
                  ),
                ],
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
                  : '${s.pickLocationNotServed} '
                        '${s.addAddressNotServedSave}',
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
