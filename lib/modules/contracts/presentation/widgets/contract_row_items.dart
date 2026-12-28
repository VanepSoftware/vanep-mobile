import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_license_plate.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_page_body.dart';

// [isBesidePeople] lines the icons up with the avatars of the same card.
VanepMenuItem contractRowItemOf(
  BuildContext context,
  ContractRowView row, {
  required ContractActionCallback onAction,
  bool isBesidePeople = false,
}) {
  final l10n = AppLocalizations.of(context)!;
  Widget leadingOf(IconData icon) => isBesidePeople
      ? VanepMenuPlainIcon(icon)
      : Icon(icon, size: 22, color: context.palette.textSecondary);
  return switch (row) {
    ContractPartyRow(:final name, :final role, :final opensProfile) =>
      VanepMenuItem(
        label: name,
        subtitle: role,
        leading: VanepPersonAvatar(name: name),
        trailing: opensProfile ? null : const SizedBox.shrink(),
        onTap: opensProfile
            ? () => onAction(ContractAction.seeOtherParty)
            : null,
      ),
    ContractStudentRow(:final student, :final caption) => VanepMenuItem(
      label: student.name,
      subtitle: caption,
      leading: VanepPersonAvatar(name: student.name),
      onTap: () => openContractStudent(context, student),
    ),
    ContractScheduleRow(:final student) => VanepMenuItem(
      label: l10n.contractScheduleRow,
      leading: leadingOf(Icons.event_repeat_outlined),
      onTap: () => openContractStudent(context, student),
    ),
    ContractVanRow(:final model, :final plate) => VanepMenuItem(
      label: model,
      leading: leadingOf(Icons.airport_shuttle_outlined),
      detail: VanepLicensePlate(plate: plate),
      trailing: const SizedBox.shrink(),
    ),
    ContractClausesRow() => VanepMenuItem(
      label: l10n.contractClausesRow,
      leading: leadingOf(
        isBesidePeople ? Icons.format_list_bulleted : Icons.checklist,
      ),
      onTap: () => onAction(ContractAction.openClauses),
    ),
    ContractPdfRow(:final label, :final hint, :final isAvailable) =>
      VanepMenuItem(
        label: label,
        subtitle: hint,
        leading: leadingOf(Icons.picture_as_pdf_outlined),
        enabled: isAvailable,
        trailing: isAvailable ? null : const SizedBox.shrink(),
        onTap: isAvailable ? () => onAction(ContractAction.openPdf) : null,
      ),
  };
}

Future<void> openContractStudent(
  BuildContext context,
  ContractStudentView student,
) {
  return openStudentDetail(
    context,
    title: student.detailTitle,
    caption: student.detailCaption,
    content: student.detail,
  );
}
