import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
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
    final total = RegistrationStep.values.length;
    return DriverNavyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n
                .driverHomeIncompleteProgress(progress.doneCount, total)
                .toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.72,
              color: DriverHomeTokens.brandMeter,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.driverHomeIncompleteTitle,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.2,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.doneCount / total,
              minHeight: 6,
              backgroundColor: const Color(0x29FFFFFF),
              valueColor: const AlwaysStoppedAnimation(
                DriverHomeTokens.brandMeter,
              ),
            ),
          ),
          const SizedBox(height: 10),
          for (final (index, step) in RegistrationStep.values.indexed)
            DriverRegistrationStepRow(
              number: '${index + 1}',
              title: registrationStepTitle(l10n, step),
              hint: step == current
                  ? registrationStepHint(l10n, progress, step)
                  : null,
              state: progress.isDone(step)
                  ? RegistrationStepState.done
                  : step == current
                  ? RegistrationStepState.current
                  : RegistrationStepState.pending,
              lineAbove: index == 0
                  ? null
                  : progress.isDone(RegistrationStep.values[index - 1]),
              lineBelow: index == RegistrationStep.values.length - 1
                  ? null
                  : progress.isDone(step),
              onTap: () => navigation.openRegistrationStep(step, progress),
            ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: DriverHomeTokens.brand,
                disabledBackgroundColor: const Color(0xB3FFFFFF),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: current == null
                  ? onSubmit
                  : () => navigation.openRegistrationStep(current, progress),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    current == null
                        ? l10n.driverHomeSubmitRegistration
                        : l10n.driverHomeIncompleteContinue,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DriverHomeTokens.brand,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    current == null ? Icons.send_outlined : Icons.arrow_forward,
                    size: 18,
                    color: DriverHomeTokens.brand,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
  RegistrationStep.personalData =>
    progress.personalDataGaps.contains(PersonalDataGap.address)
        ? l10n.driverHomeStepPersonalDataAddress
        : l10n.driverHomeStepPersonalDataBasePrice,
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

enum RegistrationStepState { done, current, pending }

class DriverRegistrationStepRow extends StatelessWidget {
  const DriverRegistrationStepRow({
    required this.number,
    required this.title,
    required this.state,
    required this.onTap,
    this.hint,
    this.lineAbove,
    this.lineBelow,
    super.key,
  });

  final String number;
  final String title;
  final String? hint;
  final RegistrationStepState state;
  final VoidCallback onTap;

  /// Track segments linking this step to its neighbours, like a timeline:
  /// null for none, true when the stretch is already walked (lit).
  final bool? lineAbove;
  final bool? lineBelow;

  static Widget segment(bool? walked) => Expanded(
    child: walked == null
        ? const SizedBox.shrink()
        : Center(
            child: Container(
              width: 2,
              color: walked
                  ? DriverHomeTokens.brandMeter
                  : const Color(0x33FFFFFF),
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final done = state == RegistrationStepState.done;
    final current = state == RegistrationStepState.current;
    return Semantics(
      button: true,
      label: done
          ? l10n.driverHomeStepDone(title)
          : current
          ? l10n.driverHomeStepCurrent(title)
          : null,
      hint: current ? hint : null,
      excludeSemantics: done || current,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      segment(lineAbove),
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: done ? DriverHomeTokens.brandMeter : null,
                          border: done
                              ? null
                              : Border.all(
                                  color: current
                                      ? DriverHomeTokens.brandMeter
                                      : const Color(0x59FFFFFF),
                                  width: 2,
                                ),
                          // The current step is marked by a halo, like
                          // VanepCurrentDot, not by a word.
                          boxShadow: current
                              ? const [
                                  BoxShadow(
                                    color: Color(0x478EC5FF),
                                    spreadRadius: 4,
                                  ),
                                ]
                              : null,
                        ),
                        child: done
                            ? const Icon(
                                Icons.check,
                                size: 17,
                                color: VanepColors.brandNavyDeep,
                              )
                            : Text(
                                number,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: current
                                      ? DriverHomeTokens.brandMeter
                                      : const Color(0xCCFFFFFF),
                                ),
                              ),
                      ),
                      segment(lineBelow),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: done ? FontWeight.w600 : FontWeight.w700,
                          color: done ? const Color(0xBFFFFFFF) : Colors.white,
                        ),
                      ),
                      if (hint case final String hint) ...[
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xB8FFFFFF),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
        color: DriverHomeTokens.surface,
        borderRadius: BorderRadius.circular(DriverHomeTokens.radiusLg),
        border: Border.all(color: DriverHomeTokens.border),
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
                decoration: const BoxDecoration(
                  color: DriverHomeTokens.actionSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top,
                  color: DriverHomeTokens.action,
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
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.72,
                          color: DriverHomeTokens.action,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.driverHomeUnderReviewHeadline,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: DriverHomeTokens.textPrimary,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.driverHomeUnderReviewSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: DriverHomeTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(height: 1, thickness: 1, color: Color(0xFFECEEF1)),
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
              decoration: const BoxDecoration(
                color: DriverHomeTokens.danger,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                color: Colors.white,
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
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: DriverHomeTokens.textPrimary,
                      height: 1.2,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reason,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: DriverHomeTokens.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFEFC9C3)),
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
        ? DriverHomeTokens.danger
        : DriverHomeTokens.action;
    return Column(
      children: [
        DriverTimelineRow(
          dot: const DriverTimelineDot.done(),
          lineBelow: DriverHomeTokens.success,
          title: switch (submittedAt) {
            final DateTime sentAt => l10n.driverHomeTimelineSentOn(
              DateFormat('dd/MM', l10n.localeName).format(sentAt),
            ),
            null => l10n.driverHomeTimelineSent,
          },
        ),
        DriverTimelineRow(
          dot: DriverTimelineDot.current(currentColor),
          lineAbove: DriverHomeTokens.success,
          lineBelow: _timelineTrack,
          title: isRejected
              ? l10n.driverHomeRejectedTitle
              : l10n.driverHomeTimelineInReview,
          semanticsLabel: l10n.driverHomeStepCurrent(
            isRejected
                ? l10n.driverHomeRejectedTitle
                : l10n.driverHomeTimelineInReview,
          ),
        ),
        DriverTimelineRow(
          dot: const DriverTimelineDot.pending(),
          lineAbove: _timelineTrack,
          title: l10n.driverHomeTimelineApproved,
          hint: l10n.driverHomeTimelineApprovedHint,
          muted: true,
        ),
      ],
    );
  }
}

const _timelineTrack = Color(0xFFDDE2E8);

/// A status dot of the review timeline: done (check), current (halo, like
/// VanepCurrentDot) or still ahead (empty ring).
class DriverTimelineDot extends StatelessWidget {
  const DriverTimelineDot.done({super.key})
    : color = DriverHomeTokens.success,
      kind = DriverTimelineDotKind.done;

  const DriverTimelineDot.current(this.color, {super.key})
    : kind = DriverTimelineDotKind.current;

  const DriverTimelineDot.pending({super.key})
    : color = const Color(0xFFC8CDD5),
      kind = DriverTimelineDotKind.pending;

  final Color color;
  final DriverTimelineDotKind kind;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: kind == DriverTimelineDotKind.done
          ? color
          : DriverHomeTokens.surface,
      border: kind == DriverTimelineDotKind.done
          ? null
          : Border.all(color: color, width: 2),
      boxShadow: kind == DriverTimelineDotKind.current
          ? [BoxShadow(color: color.withValues(alpha: 0.18), spreadRadius: 4)]
          : null,
    ),
    child: switch (kind) {
      DriverTimelineDotKind.done => const Icon(
        Icons.check,
        size: 14,
        color: Colors.white,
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
                          ? DriverHomeTokens.textSecondary
                          : DriverHomeTokens.textPrimary,
                    ),
                  ),
                  if (hint case final String hint) ...[
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: DriverHomeTokens.textSecondary,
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
                color: Color(0xFF8EC5FF),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.driverHomeBuildingHeadline,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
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
                backgroundColor: Colors.white,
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
                backgroundColor: const Color(0x14FFFFFF),
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0x29FFFFFF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => navigation.openShortcut(Shortcut.students),
              icon: const Icon(
                Icons.share_outlined,
                size: 18,
                color: Colors.white,
              ),
              label: Text(
                l10n.driverHomeShareParentGroupLink,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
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
      color: const Color(0x14FFFFFF),
      borderRadius: BorderRadius.circular(DriverHomeTokens.radiusMd),
      border: Border.all(color: const Color(0x24FFFFFF)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF8EC5FF) : Colors.transparent,
            shape: BoxShape.circle,
            border: active
                ? null
                : Border.all(color: const Color(0x66FFFFFF), width: 1.5),
          ),
          child: Text(
            number,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: active ? DriverHomeTokens.brand : Colors.white,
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
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xBAFFFFFF),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
