import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_card_frame.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

const contractEndingSoonDays = 30;

class ClientVanContractCard extends StatelessWidget {
  const ClientVanContractCard({
    required this.contract,
    required this.now,
    super.key,
  });

  final Contract contract;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ClientVanCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClientVanCardHeader(
            title: l10n.clientVansContractRowTitle,
            trailing: ContractTermChip(
              daysLeft: calendarDaysBetween(now, contract.endsOn),
            ),
          ),
          const SizedBox(height: 10),
          ClientVanCardValue(
            value: formatDayAndShortMonth(l10n, contract.endsOn),
          ),
          ClientVanCardCaption(text: l10n.clientVanContractEnd),
          const Spacer(),
          ContractTermLine(progress: contractTermProgress(contract, now)),
          const SizedBox(height: 8),
          ClientVanCardFooter(
            start: formatDayOfMonth(l10n, contract.startsOn),
            end: formatDayOfMonth(l10n, contract.endsOn),
          ),
        ],
      ),
    );
  }
}

double contractTermProgress(Contract contract, DateTime now) {
  final term = calendarDaysBetween(contract.startsOn, contract.endsOn);
  if (term <= 0) return 1;
  final elapsed = calendarDaysBetween(contract.startsOn, now);
  return (elapsed / term).clamp(0.0, 1.0);
}

class ContractTermChip extends StatelessWidget {
  const ContractTermChip({required this.daysLeft, super.key});

  final int daysLeft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final isEnding = daysLeft >= 0 && daysLeft <= contractEndingSoonDays;
    return VanepChip(
      label: isEnding
          ? l10n.clientVanContractDaysLeft(daysLeft)
          : l10n.contractStatusActive,
      background: isEnding ? palette.warningSurface : palette.successSurface,
      foreground: isEnding ? palette.warningText : palette.success,
      dotColor: isEnding ? palette.warning : palette.success,
    );
  }
}

class ContractTermLine extends StatelessWidget {
  const ContractTermLine({required this.progress, super.key});

  final double progress;

  static const height = 17.0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CustomPaint(
      size: const Size(double.infinity, height),
      painter: ContractTermPainter(
        progress: progress,
        track: palette.actionBorder,
        elapsed: palette.action,
        end: palette.textMuted,
        background: palette.card,
      ),
    );
  }
}

class ContractTermPainter extends CustomPainter {
  const ContractTermPainter({
    required this.progress,
    required this.track,
    required this.elapsed,
    required this.end,
    required this.background,
  });

  final double progress;
  final Color track;
  final Color elapsed;
  final Color end;
  final Color background;

  static const stroke = 3.0;

  static const dotRadius = 5.5;

  static const markerRadius = 8.5;

  @override
  void paint(Canvas canvas, Size size) {
    final axis = size.height / 2;
    final start = Offset(dotRadius, axis);
    final finish = Offset(size.width - dotRadius, axis);
    final today = Offset(
      markerRadius + (size.width - markerRadius * 2) * progress,
      axis,
    );
    Paint line(Color color) => Paint()
      ..color = color
      ..strokeWidth = stroke;

    canvas
      ..drawLine(start, finish, line(track))
      ..drawLine(start, today, line(elapsed))
      ..drawCircle(start, dotRadius, Paint()..color = elapsed);
    drawRing(canvas, finish, radius: dotRadius, stroke: 2.5, color: end);
    drawRing(canvas, today, radius: markerRadius, stroke: 4, color: elapsed);
  }

  void drawRing(
    Canvas canvas,
    Offset center, {
    required double radius,
    required double stroke,
    required Color color,
  }) {
    canvas
      ..drawCircle(center, radius, Paint()..color = color)
      ..drawCircle(center, radius - stroke, Paint()..color = background);
  }

  @override
  bool shouldRepaint(ContractTermPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.track != track ||
      oldDelegate.elapsed != elapsed ||
      oldDelegate.end != end ||
      oldDelegate.background != background;
}
