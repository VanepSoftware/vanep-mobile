import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_trip.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_card_frame.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_trip_line.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

class ClientVanTripCard extends StatelessWidget {
  const ClientVanTripCard({
    required this.contract,
    required this.now,
    super.key,
  });

  final Contract contract;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final trip = findNextVanTrip(contract, now);
    if (trip == null || !hasVanTripOn(contract, now)) {
      return NoVanTripTodayCard(nextTrip: trip, now: now);
    }
    return NextVanTripCard(
      trip: trip,
      now: now,
      showsSchool: contract.items.length == 1,
    );
  }
}

class NextVanTripCard extends StatelessWidget {
  const NextVanTripCard({
    required this.trip,
    required this.now,
    required this.showsSchool,
    super.key,
  });

  final VanTrip trip;
  final DateTime now;
  final bool showsSchool;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ClientVanCardFrame(
      color: VanepColors.brandNavy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClientVanCardHeader(
            title: l10n.clientVanTripNext,
            titleColor: VanepColors.onBrand,
            trailing: Text(
              tripDayLabel(l10n, trip.day, now),
              style: context.typography.fieldLabel.copyWith(
                fontSize: 14,
                color: VanepColors.onBrandMuted,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ClientVanCardValue(
                  value: formatShortClockTime(trip.time),
                  fontSize: 56,
                  color: VanepColors.onBrand,
                ),
              ),
              const SizedBox(width: 12),
              VanLegTag(leg: trip.leg),
            ],
          ),
          const Spacer(),
          ClientVanTripLine(
            leg: trip.leg,
            marks: tripLineMarksOf(l10n, trip, showsSchool: showsSchool),
            tone: TripLineTone.onBrand,
          ),
        ],
      ),
    );
  }
}

class VanLegTag extends StatelessWidget {
  const VanLegTag({required this.leg, super.key});

  final RouteLeg leg;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 36,
      padding: const EdgeInsets.only(left: 11, right: 14),
      decoration: BoxDecoration(
        color: VanepColors.brandTag,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (leg) {
              RouteLeg.outbound => Icons.school_outlined,
              RouteLeg.homebound => Icons.home_outlined,
            },
            size: 21,
            color: VanepColors.brandNavy,
          ),
          const SizedBox(width: 6),
          Text(
            routeLegLabel(l10n, leg),
            style: context.typography.cardTitle.copyWith(
              fontWeight: FontWeight.w800,
              color: VanepColors.brandNavy,
            ),
          ),
        ],
      ),
    );
  }
}

class NoVanTripTodayCard extends StatelessWidget {
  const NoVanTripTodayCard({
    required this.nextTrip,
    required this.now,
    super.key,
  });

  // Null when the contract has no trip left.
  final VanTrip? nextTrip;
  final DateTime now;

  static const padding = 20.0;

  static const titleFontSize = 32.0;

  // The room the title needs to break only between words.
  static const titleWidth = 146.0;

  // Of the card, so that text and van never meet on a narrow one.
  static const textShare = 0.52;

  static const vanShare = 0.73;

  static const vanHiddenShare = 0.36;

  double titleRoomIn(BuildContext context, double textWidth) {
    final scaler = MediaQuery.textScalerOf(context);
    return math.max(
      textWidth,
      titleWidth * scaler.scale(titleFontSize) / titleFontSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClientVanCardFrame(
      color: VanepColors.brandNavy,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final vanWidth = constraints.maxWidth * vanShare;
          final textWidth = (constraints.maxWidth - padding * 2) * textShare;
          return Stack(
            children: [
              Positioned(
                right: -vanWidth * vanHiddenShare,
                bottom: 28,
                child: Transform.flip(
                  flipX: true,
                  child: VanepIllustration(
                    asset: VanepIllustrationAsset.vanWhiteBlueStripe,
                    width: vanWidth,
                    backdrop: VanepIllustrationBackdrop.brand,
                  ),
                ),
              ),
              Positioned(
                left: padding,
                top: padding,
                width: textWidth,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: titleRoomIn(context, textWidth),
                    child: buildTitle(context),
                  ),
                ),
              ),
              if (nextTrip case final nextTrip?)
                Positioned(
                  left: padding,
                  bottom: padding,
                  width: textWidth,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomLeft,
                    child: buildNextTrip(context, nextTrip),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget buildTitle(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Text(
      nextTrip == null ? l10n.clientVanNoMoreTrips : l10n.clientVanNoTripToday,
      style: context.typography.pageTitle.copyWith(
        fontSize: titleFontSize,
        height: 1.12,
        letterSpacing: -0.9,
        color: VanepColors.onBrand,
      ),
    );
  }

  Widget buildNextTrip(BuildContext context, VanTrip nextTrip) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.clientVanTripNext,
          style: context.typography.ratingLabel.copyWith(
            fontWeight: FontWeight.w600,
            color: VanepColors.onBrandLabel,
          ),
        ),
        Text(
          l10n.clientVanTripDayTime(
            tripDayLabel(l10n, nextTrip.day, now),
            formatShortClockTime(nextTrip.time),
          ),
          style: context.typography.cardTitle.copyWith(
            fontSize: 15,
            color: VanepColors.onBrand,
          ),
        ),
      ],
    );
  }
}

class FirstVanTripCard extends StatelessWidget {
  const FirstVanTripCard({
    required this.contract,
    required this.now,
    super.key,
  });

  final Contract contract;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final trip = findNextVanTrip(contract, now);
    return ClientVanCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClientVanCardHeader(
            title: trip == null
                ? l10n.clientVansContractRowTitle
                : l10n.clientVanTripFirst,
            trailing: VanepChip(
              label: l10n.contractStatusSigned,
              background: context.palette.successSurface,
              foreground: context.palette.success,
              dotColor: context.palette.success,
            ),
          ),
          const SizedBox(height: 10),
          ClientVanCardValue(
            value: formatDayAndShortMonth(l10n, trip?.day ?? contract.startsOn),
          ),
          if (trip != null) ...[
            ClientVanCardCaption(text: firstTripDescription(l10n, trip)),
            const Spacer(),
            ClientVanTripLine(
              leg: trip.leg,
              marks: tripLineMarksOf(
                l10n,
                trip,
                showsSchool: contract.items.length == 1,
              ),
              tone: TripLineTone.plain(context.palette),
            ),
          ] else
            ClientVanCardCaption(text: l10n.clientVanContractStart),
        ],
      ),
    );
  }
}
