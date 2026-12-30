import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/formatters/upper_case_input_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/value_objects/van_registration.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_cubit.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_state.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/formatters/driver_van_labels.dart';

const int maxVanPlateLength = 8;

class VanRegistrationForm extends StatefulWidget {
  const VanRegistrationForm({this.showSubmitButton = true, super.key});

  /// False when the page puts the button in its bottom bar.
  final bool showSubmitButton;

  @override
  State<VanRegistrationForm> createState() => VanRegistrationFormState();
}

class VanRegistrationFormState extends State<VanRegistrationForm> {
  final Map<VanField, TextEditingController> controllers = {
    for (final field in VanField.values) field: TextEditingController(),
  };

  @override
  void initState() {
    super.initState();
    final draft = context.read<DriverVansCubit>().state.draft;
    for (final field in VanField.values) {
      controllers[field]!.text = draft.valueOf(field);
    }
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<DriverVansCubit, DriverVansState>(
      builder: (context, state) {
        final cubit = context.read<DriverVansCubit>();

        Widget fieldFor(
          VanField field, {
          TextInputType? keyboardType,
          List<TextInputFormatter>? inputFormatters,
          int? maxLength,
          bool last = false,
        }) {
          return VanepTextField(
            label: vanFieldLabel(l10n, field),
            isRequired: true,
            hintText: vanFieldHint(l10n, field),
            controller: controllers[field]!,
            errorText: vanFieldErrorLabel(
              l10n,
              field,
              state.fieldErrors[field],
            ),
            enabled: !state.isRegistering,
            keyboardType: keyboardType,
            textInputAction: last ? TextInputAction.done : TextInputAction.next,
            onSubmitted: last && !state.isRegistering
                ? (_) => cubit.register()
                : null,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            onChanged: (value) => cubit.updateDraft(field, value),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...withSpacing([
              fieldFor(
                VanField.plate,
                inputFormatters: const [UpperCaseInputFormatter()],
                maxLength: maxVanPlateLength,
              ),
              fieldFor(VanField.brand),
              fieldFor(VanField.model),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: fieldFor(
                      VanField.manufactureYear,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 4,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: fieldFor(
                      VanField.capacity,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 2,
                    ),
                  ),
                ],
              ),
              fieldFor(VanField.color, last: true),
            ], 20),
            if (widget.showSubmitButton) ...[
              const SizedBox(height: 24),
              VanRegisterButton(state: state),
            ],
          ],
        );
      },
    );
  }
}

class VanRegisterButton extends StatelessWidget {
  const VanRegisterButton({required this.state, super.key});

  final DriverVansState state;

  @override
  Widget build(BuildContext context) => VanepPrimaryButton(
    label: AppLocalizations.of(context)!.driverVanRegister,
    isLoading: state.isRegistering,
    onPressed: context.read<DriverVansCubit>().register,
  );
}
