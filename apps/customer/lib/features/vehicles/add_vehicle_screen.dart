import 'package:customer/router/routes.dart';
import 'package:customer/src/l10n/app_strings.dart';
import 'package:dcw_core/dcw_core.dart';
import 'package:dcw_data/dcw_data.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Adds a car.
///
/// The vehicle class is the single most consequential field here: it drives
/// every price in the catalogue, so it is a deliberate choice rather than
/// something inferred from the make and model.
class AddVehicleScreen extends ConsumerStatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  ConsumerState<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends ConsumerState<AddVehicleScreen> {
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _registration = TextEditingController();
  final _color = TextEditingController();

  VehicleClass _vehicleClass = VehicleClass.hatchback;
  bool _isSaving = false;
  String? _makeError;
  String? _modelError;
  String? _registrationError;
  String? _generalError;

  @override
  void dispose() {
    _make.dispose();
    _model.dispose();
    _registration.dispose();
    _color.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final registration = Validators.registrationNumber(_registration.text);

    setState(() {
      _makeError = _make.text.trim().isEmpty ? s.addAddressRequired : null;
      _modelError = _model.text.trim().isEmpty ? s.addAddressRequired : null;
      _registrationError = registration.isErr
          ? s.addVehicleRegistrationInvalid
          : null;
      _generalError = null;
    });

    if (_makeError != null || _modelError != null || registration.isErr) {
      return;
    }

    setState(() => _isSaving = true);

    final result = await ref
        .read(vehicleRepositoryProvider)
        .create(
          Vehicle(
            // Assigned by the database; the value here is never persisted.
            id: '',
            userId: '',
            make: _make.text.trim(),
            model: _model.text.trim(),
            // Normalised, so what is stored matches the database CHECK.
            registrationNo: registration.valueOrNull!,
            vehicleClass: _vehicleClass,
            color: _color.text.trim().isEmpty ? null : _color.text.trim(),
          ),
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    result.fold(
      (_) {
        ref.invalidate(myVehiclesProvider);
        // Guarded: reached by a deep link there is no history to pop, and an
        // unguarded pop throws rather than going anywhere sensible.
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(Routes.vehicles);
        }
      },
      (failure) => setState(
        () => _generalError = switch (failure.code) {
          '23505' || 'conflict.slot_full' => s.addVehicleDuplicate,
          final code when code.startsWith('network') => s.commonOffline,
          _ => s.addVehicleSaveFailed,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(s.vehiclesAdd)),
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
                      label: 'Make',
                      controller: _make,
                      hint: s.addVehicleMakeHint,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      errorText: _makeError,
                    ),
                    DcwTextField(
                      label: s.addVehicleModel,
                      controller: _model,
                      hint: 'City',
                      textInputAction: TextInputAction.next,
                      errorText: _modelError,
                    ),
                    DcwTextField(
                      label: s.addVehicleRegistration,
                      controller: _registration,
                      hint: s.addVehicleRegistrationHint,
                      textInputAction: TextInputAction.next,
                      errorText: _registrationError,
                      inputFormatters: [
                        UpperCaseTextFormatter(),
                        LengthLimitingTextInputFormatter(13),
                      ],
                    ),
                    DcwTextField(
                      label: s.addVehicleColour,
                      controller: _color,
                      hint: s.addVehicleColourHint,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: DcwSpacing.sm),
                    Text(
                      s.addVehicleType,
                      style: context.text.labelSmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: DcwSpacing.sm),
                    Text(
                      s.addVehicleTypeHelper,
                      style: context.text.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: DcwSpacing.md),
                    Wrap(
                      spacing: DcwSpacing.sm,
                      runSpacing: DcwSpacing.sm,
                      children: [
                        for (final option in VehicleClass.values)
                          DcwSlotChip(
                            label: switch (option) {
                              VehicleClass.hatchback => 'Hatchback',
                              VehicleClass.sedan => 'Sedan',
                              VehicleClass.suv => 'SUV',
                              VehicleClass.luxury => 'Luxury',
                              VehicleClass.bike => 'Two wheeler',
                            },
                            isSelected: _vehicleClass == option,
                            onTap: () => setState(() => _vehicleClass = option),
                          ),
                      ],
                    ),
                    if (_generalError != null) ...[
                      const SizedBox(height: DcwSpacing.lg),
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
                label: s.addVehicleSave,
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

/// Plates are upper case everywhere they appear, so the field enforces it as
/// the user types rather than surprising them at save.
class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => TextEditingValue(
    text: newValue.text.toUpperCase(),
    selection: newValue.selection,
  );
}
