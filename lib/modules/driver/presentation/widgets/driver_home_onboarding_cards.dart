import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_steps_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_main_card.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_primitives.dart';

class DriverIncompleteCard extends StatelessWidget {
  const DriverIncompleteCard({
    required this.progress,
    required this.navigation,
    this.onSubmit,
    super.key,
  });

  final RegistrationProgress progress;
  final DriverHomeNavigation navigation;

  /// Sends the registration once every step is done; null while busy.
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final current = progress.currentStep;
    return VanepStepsCard(
      overline: l10n.driverHomeIncompleteProgress(
        progress.doneCount,
        RegistrationStep.values.length,
      ),
      title: l10n.driverHomeIncompleteTitle,
      steps: [
        for (final step in RegistrationStep.values)
          VanepStep(
            title: registrationStepTitle(l10n, step),
            hint: step == current
                ? registrationStepHint(l10n, progress, step)
                : null,
            state: progress.isDone(step)
                ? VanepStepState.done
                : step == current
                ? VanepStepState.current
                : VanepStepState.pending,
            onTap: () => navigation.openRegistrationStep(step, progress),
          ),
      ],
      actionLabel: current == null
          ? l10n.driverHomeSubmitRegistration
          : l10n.vanepStepsContinue,
      actionIcon: current == null ? Icons.send_outlined : Icons.arrow_forward,
      onAction: current == null
          ? onSubmit
          : () => navigation.openRegistrationStep(current, progress),
    );
  }
}

String registrationStepTitle(
  AppLocalizations l10n,
  RegistrationStep step,
) => switch (step) {
  RegistrationStep.personalData => l10n.driverHomeIncompleteStepPersonalData,
  RegistrationStep.van => l10n.driverHomeIncompleteStepVan,
  RegistrationStep.documents => l10n.driverHomeIncompleteStepDocuments,
  RegistrationStep.serviceAreas => l10n.driverHomeIncompleteStepServiceAreas,
};

String registrationStepHint(
  AppLocalizations l10n,
  RegistrationProgress progress,
  RegistrationStep step,
) => switch (step) {
  RegistrationStep.personalData => l10n.driverHomeStepPersonalDataAddress,
  RegistrationStep.van => l10n.driverHomeStepVanHint,
  RegistrationStep.documents => switch (progress.licenseGap) {
    DriverLicenseGap.rejected => l10n.driverHomeStepLicenseRejected,
    DriverLicenseGap.expired => l10n.driverHomeStepLicenseExpired,
    DriverLicenseGap.category => l10n.driverHomeStepLicenseCategory,
    _ =>
      progress.pendingDocumentCount > 0
          ? l10n.driverHomeStepDocumentsPending(progress.pendingDocumentCount)
          : l10n.driverHomeStepDocumentsHint,
  },
  RegistrationStep.serviceAreas => l10n.driverHomeStepServiceAreasHint,
};

class DriverUnderReviewCard extends StatelessWidget {
  const DriverUnderReviewCard({this.submittedAt, super.key});

  final DateTime? submittedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(DriverHomeTokens.radiusLg),
        border: Border.all(color: context.palette.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: context.palette.actionSurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top,
                  color: context.palette.action,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: l10n.driverHomeReviewTitle,
                      child: Text(
                        l10n.driverHomeUnderReviewOverline.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.72,
                          color: context.palette.action,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.driverHomeUnderReviewHeadline,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: context.palette.textPrimary,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.driverHomeUnderReviewSubtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(
              height: 1,
              thickness: 1,
              color: context.palette.divider,
            ),
          ),
          DriverReviewTimeline(isRejected: false, submittedAt: submittedAt),
        ],
      ),
    );
  }
}

class DriverRejectedCard extends StatelessWidget {
  const DriverRejectedCard({
    required this.data,
    required this.navigation,
    this.onSubmit,
    super.key,
  });

  final DriverHomeData data;
  final DriverHomeNavigation navigation;

  /// Sends again when nothing is left to fix; null while busy.
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final reason = data.rejectionReason ?? l10n.driverHomeRejectedDescription;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: context.palette.danger,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                color: context.palette.onAction,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.driverHomeRejectedTitle,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: context.palette.textPrimary,
                      height: 1.2,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reason,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.palette.dangerText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Divider(
            height: 1,
            thickness: 1,
            color: context.palette.dangerBorder,
          ),
        ),
        DriverReviewTimeline(
          isRejected: true,
          submittedAt: data.progress.submittedAt,
        ),
        const SizedBox(height: 16),
        switch (data.progress.currentStep) {
          final RegistrationStep step => VanepPrimaryButton(
            label: l10n.driverHomeResubmit,
            onPressed: () =>
                navigation.openRegistrationStep(step, data.progress),
          ),
          null => VanepPrimaryButton(
            label: l10n.driverHomeResubmitRegistration,
            onPressed: onSubmit,
          ),
        },
      ],
    );
  }
}

class DriverReviewTimeline extends StatelessWidget {
  const DriverReviewTimeline({
    required this.isRejected,
    this.submittedAt,
    super.key,
  });

  final bool isRejected;
  final DateTime? submittedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentColor = isRejected
        ? context.palette.danger
        : context.palette.action;
    return Column(
      children: [
        DriverTimelineRow(
          dot: const DriverTimelineDot.done(),
          lineBelow: context.palette.success,
          title: switch (submittedAt) {
            final DateTime sentAt => l10n.driverHomeTimelineSentOn(
              DateFormat('dd/MM', l10n.localeName).format(sentAt),
            ),
            null => l10n.driverHomeTimelineSent,
          },
        ),
        DriverTimelineRow(
          dot: DriverTimelineDot.current(currentColor),
          lineAbove: context.palette.success,
          lineBelow: context.palette.divider,
          title: isRejected
              ? l10n.driverHomeRejectedTitle
              : l10n.driverHomeTimelineInReview,
          semanticsLabel: l10n.vanepStepCurrent(
            isRejected
                ? l10n.driverHomeRejectedTitle
                : l10n.driverHomeTimelineInReview,
          ),
        ),
        DriverTimelineRow(
          dot: const DriverTimelineDot.pending(),
          lineAbove: context.palette.divider,
          title: l10n.driverHomeTimelineApproved,
          hint: l10n.driverHomeTimelineApprovedHint,
          muted: true,
        ),
      ],
    );
  }
}

/// A status dot of the review timeline: done (check), current (halo, like
/// VanepCurrentDot) or still ahead (empty ring).
class DriverTimelineDot extends StatelessWidget {
  const DriverTimelineDot.done({super.key})
    : currentColor = null,
      kind = DriverTimelineDotKind.done;

  const DriverTimelineDot.current(Color this.currentColor, {super.key})
    : kind = DriverTimelineDotKind.current;

  const DriverTimelineDot.pending({super.key})
    : currentColor = null,
      kind = DriverTimelineDotKind.pending;

  final Color? currentColor;
  final DriverTimelineDotKind kind;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      DriverTimelineDotKind.done => context.palette.success,
      DriverTimelineDotKind.current => currentColor ?? context.palette.action,
      DriverTimelineDotKind.pending => context.palette.inputBorder,
    };
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kind == DriverTimelineDotKind.done
            ? color
            : context.palette.card,
        border: kind == DriverTimelineDotKind.done
            ? null
            : Border.all(color: color, width: 2),
        boxShadow: kind == DriverTimelineDotKind.current
            ? [BoxShadow(color: color.withValues(alpha: 0.18), spreadRadius: 4)]
            : null,
      ),
      child: switch (kind) {
        DriverTimelineDotKind.done => Icon(
          Icons.check,
          size: 14,
          color: context.palette.onAction,
        ),
        DriverTimelineDotKind.current => Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        DriverTimelineDotKind.pending => null,
      },
    );
  }
}

enum DriverTimelineDotKind { done, current, pending }

class DriverTimelineRow extends StatelessWidget {
  const DriverTimelineRow({
    required this.dot,
    required this.title,
    this.hint,
    this.lineAbove,
    this.lineBelow,
    this.muted = false,
    this.semanticsLabel,
    super.key,
  });

  final Widget dot;
  final String title;
  final String? hint;

  /// Colors of the track linking this dot to its neighbours; null for none.
  final Color? lineAbove;
  final Color? lineBelow;
  final bool muted;
  final String? semanticsLabel;

  static Widget segment(Color? color) => Expanded(
    child: color == null
        ? const SizedBox.shrink()
        : Center(child: Container(width: 2, color: color)),
  );

  @override
  Widget build(BuildContext context) {
    final row = IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [segment(lineAbove), dot, segment(lineBelow)],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: muted ? FontWeight.w600 : FontWeight.w700,
                      color: muted
                          ? context.palette.textSecondary
                          : context.palette.textPrimary,
                    ),
                  ),
                  if (hint case final String hint) ...[
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
    final label = semanticsLabel;
    if (label == null) return row;
    return Semantics(label: label, excludeSemantics: true, child: row);
  }
}

class DriverBuildingRouteCard extends StatelessWidget {
  const DriverBuildingRouteCard({required this.navigation, super.key});

  final DriverHomeNavigation navigation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DriverNavyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: l10n.driverHomeBuildingTitle,
            child: Text(
              l10n.driverHomeBuildingOverline.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.72,
                color: VanepColors.brandMeter,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.driverHomeBuildingHeadline,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: VanepColors.onBrand,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 16),
          DriverBuildingStepTile(
            number: '1',
            title: l10n.driverHomeBuildingStep1Title,
            subtitle: l10n.driverHomeBuildingStep1Hint,
            active: true,
          ),
          const SizedBox(height: 10),
          DriverBuildingStepTile(
            number: '2',
            title: l10n.driverHomeBuildingStep2Title,
            subtitle: l10n.driverHomeBuildingStep2Hint,
            active: false,
          ),
          const SizedBox(height: 10),
          DriverBuildingStepTile(
            number: '3',
            title: l10n.driverHomeBuildingStep3Title,
            subtitle: l10n.driverHomeBuildingStep3Hint,
            active: false,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: VanepColors.onBrand,
                foregroundColor: DriverHomeTokens.brand,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => navigation.openShortcut(Shortcut.students),
              icon: const Icon(
                Icons.person_add_outlined,
                size: 20,
                color: DriverHomeTokens.brand,
              ),
              label: Text(
                l10n.driverHomeAddStudents,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: DriverHomeTokens.brand,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: VanepColors.onBrandSurface,
                foregroundColor: VanepColors.onBrand,
                side: const BorderSide(color: VanepColors.onBrandProgressTrack),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => navigation.openShortcut(Shortcut.students),
              icon: const Icon(
                Icons.share_outlined,
                size: 18,
                color: VanepColors.onBrand,
              ),
              label: Text(
                l10n.driverHomeShareParentGroupLink,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: VanepColors.onBrand,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DriverBuildingStepTile extends StatelessWidget {
  const DriverBuildingStepTile({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.active,
    super.key,
  });

  final String number;
  final String title;
  final String subtitle;
  final bool active;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: VanepColors.onBrandSurface,
      borderRadius: BorderRadius.circular(DriverHomeTokens.radiusMd),
      border: Border.all(color: VanepColors.onBrandBorder),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? VanepColors.brandMeter : Colors.transparent,
            shape: BoxShape.circle,
            border: active
                ? null
                : Border.all(
                    color: VanepColors.onBrandOutlineStrong,
                    width: 1.5,
                  ),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? DriverHomeTokens.brand : VanepColors.onBrand,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: VanepColors.onBrand,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: VanepColors.onBrandSubtle,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
