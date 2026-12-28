import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_segmented_control.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/draft_error_texts.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_week.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/week_schedule_editor.dart';

class ComposerScheduleStep extends StatefulWidget {
  const ComposerScheduleStep({
    required this.setup,
    required this.errors,
    required this.cubit,
    super.key,
  });

  final ProposalComposerSetup setup;
  final Set<ProposalDraftError> errors;
  final ProposalComposerCubit cubit;

  @override
  State<ComposerScheduleStep> createState() => ComposerScheduleStepState();
}

class ComposerScheduleStepState extends State<ComposerScheduleStep> {
  int selectedIndex = 0;

  String nameOf(ProposalDraftItem item) =>
      requestItemOf(widget.setup.request, item).dependentFirstName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final items = widget.setup.draft.items;
    final selected = items[selectedIndex];
    final namesWithoutTime = [
      for (final item in items)
        if (!item.hasAllTimes) nameOf(item),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (items.length > 1) ...[
          VanepSegmentedControl<int>(
            segments: [
              for (final (index, item) in items.indexed)
                VanepSegment(value: index, label: nameOf(item)),
            ],
            selected: selectedIndex,
            onSelected: (index) => setState(() => selectedIndex = index),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        WeekScheduleEditor(
          key: ValueKey(selected.dependentToken),
          item: selected,
          studentName: nameOf(selected),
          onChanged: widget.cubit.changeStudentWeek,
        ),
        DraftErrorTexts(errors: widget.errors),
        // The button waits for every student, also the ones not on screen.
        if (items.length > 1 && namesWithoutTime.isNotEmpty) ...[
          const SizedBox(height: detailSectionSpacing),
          VanepInlineNote(
            text: l10n.proposalComposerMissingTimes(
              joinNames(l10n, namesWithoutTime),
            ),
          ),
        ],
      ],
    );
  }
}

DriverRequestItem requestItemOf(
  DriverServiceRequest request,
  ProposalDraftItem item,
) {
  return request.items.firstWhere(
    (requested) => requested.dependentToken == item.dependentToken,
  );
}
