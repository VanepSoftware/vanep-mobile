import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/driver_display_name.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_edit_cubit.dart';

class ProfessionalDataEditPage extends StatelessWidget {
  const ProfessionalDataEditPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProfessionalDataEditCubit>();
    return BlocConsumer<ProfessionalDataEditCubit, ProfessionalDataEditState>(
      listenWhen: (previous, current) =>
          (current.saved && !previous.saved) ||
          (current.saveFailed && !previous.saveFailed),
      listener: (context, state) {
        if (state.saved) {
          VanepFeedback.showInfo(context, l10n.professionalEditSaved);
          Navigator.of(context).pop(true);
        } else {
          VanepFeedback.showError(context, l10n.professionalEditSaveError);
        }
      },
      builder: (context, state) {
        final data = state.data;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(title: l10n.professionalEditTitle),
          body: switch (state.status) {
            ProfessionalDataEditStatus.failed => VanepErrorView(
              message: l10n.professionalDataLoadError,
              retryLabel: l10n.professionalDataRetry,
              onRetry: cubit.load,
            ),
            ProfessionalDataEditStatus.ready when data != null =>
              ProfessionalDataEditForm(
                data: data,
                isSaving: state.isSaving,
                onSave: cubit.save,
              ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }
}

class ProfessionalDataEditForm extends StatefulWidget {
  const ProfessionalDataEditForm({
    required this.data,
    required this.isSaving,
    required this.onSave,
    super.key,
  });

  final DriverProfessionalData data;
  final bool isSaving;
  final ValueChanged<DriverProfessionalData> onSave;

  @override
  State<ProfessionalDataEditForm> createState() =>
      _ProfessionalDataEditFormState();
}

class _ProfessionalDataEditFormState extends State<ProfessionalDataEditForm> {
  late final _displayName = TextEditingController(
    text: widget.data.displayName,
  );
  late final _bio = TextEditingController(text: widget.data.bio ?? '');
  late final _experience = TextEditingController(
    text: widget.data.experienceYears?.toString() ?? '',
  );
  late final _wait = TextEditingController(
    text: widget.data.waitToleranceMinutes?.toString() ?? '',
  );
  late final _cnpj = TextEditingController(text: widget.data.cnpj ?? '');
  late String? _start = widget.data.workStartTime;
  late String? _end = widget.data.workEndTime;
  late final Set<String> _days = {...widget.data.workDays};
  bool _submitted = false;

  @override
  void dispose() {
    _displayName.dispose();
    _bio.dispose();
    _experience.dispose();
    _wait.dispose();
    _cnpj.dispose();
    super.dispose();
  }

  bool _validNumber(String text) {
    final value = text.trim();
    return value.isEmpty || (int.tryParse(value) ?? -1) >= 0;
  }

  String get _cnpjDigits => _cnpj.text.replaceAll(RegExp(r'\D'), '');

  bool get _valid {
    return _displayName.text.trim().isNotEmpty &&
        _validNumber(_experience.text) &&
        _validNumber(_wait.text) &&
        (_cnpjDigits.isEmpty || _cnpjDigits.length == 14);
  }

  void _submit() {
    setState(() => _submitted = true);
    if (!_valid) return;
    final bio = _bio.text.trim();
    widget.onSave(
      DriverProfessionalData(
        token: widget.data.token,
        displayName: _displayName.text.trim(),
        bio: bio.isEmpty ? null : bio,
        cnpj: _cnpjDigits.isEmpty ? null : _cnpjDigits,
        experienceYears: int.tryParse(_experience.text.trim()),
        workStartTime: _start,
        workEndTime: _end,
        workDays: [
          for (final day in weekDays)
            if (_days.contains(day)) day,
        ],
        waitToleranceMinutes: int.tryParse(_wait.text.trim()),
        available: widget.data.available,
      ),
    );
  }

  Future<void> _pickTime(String? current, ValueChanged<String> onPicked) async {
    final parts = current?.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: parts == null || parts.length < 2
          ? const TimeOfDay(hour: 8, minute: 0)
          : TimeOfDay(
              hour: int.tryParse(parts[0]) ?? 8,
              minute: int.tryParse(parts[1]) ?? 0,
            ),
    );
    if (picked == null || !mounted) return;
    final hour = picked.hour.toString().padLeft(2, '0');
    final minute = picked.minute.toString().padLeft(2, '0');
    setState(() => onPicked('$hour:$minute'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final enabled = !widget.isSaving;
    final dayLabels = {
      'MONDAY': l10n.weekdayShortMonday,
      'TUESDAY': l10n.weekdayShortTuesday,
      'WEDNESDAY': l10n.weekdayShortWednesday,
      'THURSDAY': l10n.weekdayShortThursday,
      'FRIDAY': l10n.weekdayShortFriday,
      'SATURDAY': l10n.weekdayShortSaturday,
      'SUNDAY': l10n.weekdayShortSunday,
    };
    String? numberError(String text) => _submitted && !_validNumber(text)
        ? l10n.professionalEditNumberInvalid
        : null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              VanepTextField(
                label: l10n.driverDisplayNameLabel,
                controller: _displayName,
                onChanged: (_) => setState(() {}),
                enabled: enabled,
                isRequired: true,
                hintText: l10n.driverDisplayNameHint,
                supportText: l10n.driverDisplayNameSupport,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(driverDisplayNameMaxLength),
                ],
                errorText: _submitted && _displayName.text.trim().isEmpty
                    ? l10n.driverDisplayNameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              VanepTextField(
                label: l10n.professionalEditBio,
                controller: _bio,
                onChanged: (_) {},
                enabled: enabled,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
              ),
              const SizedBox(height: 16),
              VanepTextField(
                label: l10n.professionalEditExperience,
                controller: _experience,
                onChanged: (_) {},
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: numberError(_experience.text),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _TimeField(
                      label: l10n.professionalEditWorkStart,
                      value: _start,
                      emptyLabel: l10n.professionalEditPickTime,
                      onTap: enabled
                          ? () => _pickTime(_start, (value) => _start = value)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeField(
                      label: l10n.professionalEditWorkEnd,
                      value: _end,
                      emptyLabel: l10n.professionalEditPickTime,
                      onTap: enabled
                          ? () => _pickTime(_end, (value) => _end = value)
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.professionalEditWorkDays,
                style: context.typography.sectionTitle,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final day in weekDays)
                    FilterChip(
                      label: Text(dayLabels[day]!),
                      selected: _days.contains(day),
                      onSelected: enabled
                          ? (selected) => setState(
                              () =>
                                  selected ? _days.add(day) : _days.remove(day),
                            )
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              VanepTextField(
                label: l10n.professionalEditWaitTime,
                controller: _wait,
                onChanged: (_) {},
                enabled: enabled,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                errorText: numberError(_wait.text),
              ),
              const SizedBox(height: 16),
              VanepTextField(
                label: l10n.professionalEditCnpj,
                controller: _cnpj,
                onChanged: (_) {},
                enabled: enabled,
                keyboardType: TextInputType.number,
                errorText:
                    _submitted &&
                        _cnpjDigits.isNotEmpty &&
                        _cnpjDigits.length != 14
                    ? l10n.professionalEditCnpjInvalid
                    : null,
              ),
            ],
          ),
        ),
        VanepBottomBar(
          child: VanepPrimaryButton(
            label: l10n.professionalEditSave,
            isLoading: widget.isSaving,
            onPressed: enabled ? _submit : null,
          ),
        ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.emptyLabel,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String emptyLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.schedule),
        ),
        child: Text(value ?? emptyLabel),
      ),
    );
  }
}
