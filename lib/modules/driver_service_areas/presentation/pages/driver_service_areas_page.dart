import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_place_autocomplete_field.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/entities/service_area_draft.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/usecases/replace_my_service_areas.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/cubit/driver_service_areas_cubit.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/cubit/driver_service_areas_state.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/formatters/service_area_failure_label.dart';

class DriverServiceAreasPage extends StatelessWidget {
  const DriverServiceAreasPage({required this.autocomplete, super.key});

  final PlaceAutocompleteController autocomplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocConsumer<DriverServiceAreasCubit, DriverServiceAreasState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == DriverServiceAreasStatus.saved,
      listener: (context, state) {
        VanepFeedback.showInfo(context, l10n.serviceAreasSaved);
        Navigator.of(context).maybePop();
      },
      builder: (context, state) {
        final cubit = context.read<DriverServiceAreasCubit>();
        final loadFailure = state.status == DriverServiceAreasStatus.loadFailed
            ? state.failure
            : null;

        return Scaffold(
          backgroundColor: context.palette.card,
          appBar: const VanepAppBar(),
          body: loadFailure != null
              ? ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    VanepErrorView(
                      message: l10n.serviceAreasLoadError,
                      detail: serviceAreaFailureLabel(l10n, loadFailure),
                      retryLabel: l10n.driversRetryButton,
                      onRetry: cubit.loadMyAreas,
                    ),
                  ],
                )
              : ServiceAreasEditor(state: state, autocomplete: autocomplete),
          bottomNavigationBar: loadFailure != null
              ? null
              : VanepBottomBar(
                  child: VanepPrimaryButton(
                    label: l10n.serviceAreasSave,
                    isLoading: state.isSaving,
                    onPressed: state.canSave ? cubit.saveAreas : null,
                  ),
                ),
        );
      },
    );
  }
}

class ServiceAreasEditor extends StatelessWidget {
  const ServiceAreasEditor({
    required this.state,
    required this.autocomplete,
    super.key,
  });

  final DriverServiceAreasState state;
  final PlaceAutocompleteController autocomplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverServiceAreasCubit>();
    final failure = state.failure;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        VanepPageHeader(title: l10n.serviceAreasTitle),
        VanepPlaceAutocompleteField(
          controller: autocomplete,
          enabled: state.canAddMore && !state.isSaving,
          hint: l10n.serviceAreasSearchHint,
          emptyLabel: l10n.placeAutocompleteNoResults,
          networkErrorLabel: l10n.placeAutocompleteNetworkError,
          keyErrorLabel: l10n.placeAutocompleteKeyError,
          retryLabel: l10n.placeAutocompleteRetry,
          onSelected: (selection) => cubit.addDraft(
            ServiceAreaDraft(
              placeId: selection.suggestion.placeId,
              label: selection.suggestion.primaryText,
              sessionToken: selection.sessionToken,
            ),
          ),
        ),
        if (!state.canAddMore) ...[
          const SizedBox(height: 10),
          VanepInlineNote(text: l10n.serviceAreasMaxReached),
        ],
        if (failure != null) ...[
          const SizedBox(height: 16),
          VanepNoticeBanner(
            icon: Icons.error_outline,
            message: serviceAreaFailureLabel(l10n, failure),
          ),
        ],
        const SizedBox(height: 28),
        VanepSection(
          title: l10n.serviceAreasListTitle,
          note: state.isLoadingAreas
              ? null
              : l10n.serviceAreasCount(state.drafts.length, maxServiceAreas),
          child: ServiceAreasList(state: state),
        ),
      ],
    );
  }
}

class ServiceAreasList extends StatelessWidget {
  const ServiceAreasList({required this.state, super.key});

  final DriverServiceAreasState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverServiceAreasCubit>();

    if (state.isLoadingAreas) {
      return const VanepSkeletonList(
        count: 1,
        spacing: 0,
        buildPlaceholder: buildServiceAreaCardSkeleton,
      );
    }
    if (state.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          l10n.serviceAreasEmpty,
          style: context.typography.cardSubtitle,
        ),
      );
    }
    return VanepMenuCard(
      items: [
        for (final draft in state.drafts)
          VanepMenuItem(
            label: draft.label,
            icon: Icons.place_outlined,
            warningSubtitle: draft.looksCityWide
                ? l10n.serviceAreasCityWideHint
                : null,
            trailing: IconButton(
              tooltip: l10n.serviceAreasRemove,
              icon: Icon(Icons.close, color: context.palette.textSecondary),
              onPressed: state.isSaving
                  ? null
                  : () => cubit.removeDraft(draft.identity),
            ),
          ),
      ],
    );
  }
}

Widget buildServiceAreaCardSkeleton(BuildContext context) {
  return VanepCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var index = 0; index < 2; index++) ...[
          if (index > 0)
            Divider(
              height: 1,
              thickness: 1,
              indent: 14,
              endIndent: 14,
              color: context.palette.divider,
            ),
          const Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Bone.circle(size: 40),
                SizedBox(width: 12),
                Expanded(child: Bone.text(words: 3, fontSize: 16)),
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Bone.icon(size: 24),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
