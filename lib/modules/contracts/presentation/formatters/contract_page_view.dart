import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_students_view.dart';

enum ContractAction {
  review,
  reopenSigning,
  refresh,
  talkToSupport,
  openPersonalData,
  talk,
  call,
  seeOtherParty,
  seeVan,
  seeVans,
  seeVanStudents,
  seeNegotiations,
  seeTodayRoute,
  searchDriver,
  requestQuote,
  requestChange,
  seeInstallments,
  seeContract,
  openClauses,
  openPdf,
  refuse,
  cancel,
}

enum ContractTone { positive, attention, negative, neutral }

class ContractHeroView {
  const ContractHeroView({
    required this.illustration,
    required this.title,
    this.text,
    this.deadline,
    this.isInCard = false,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;
  final ContractDeadlineView? deadline;
  final bool isInCard;
}

class ContractDeadlineView {
  const ContractDeadlineView({required this.text, required this.isUrgent});

  final String text;
  final bool isUrgent;
}

class ContractBannerView {
  const ContractBannerView({
    required this.tone,
    required this.title,
    required this.message,
  });

  final VanepNoticeTone tone;
  final String title;
  final String message;
}

// Who cancelled and why, in neutral words.
class ContractClosureView {
  const ContractClosureView({
    required this.icon,
    required this.title,
    this.text,
  });

  final IconData icon;
  final String title;
  final String? text;
}

class ContractStatusView {
  const ContractStatusView({
    required this.icon,
    required this.label,
    required this.tone,
    this.date,
  });

  final IconData icon;
  final String label;
  final ContractTone tone;
  final String? date;
}

// The other party (the students, for the driver) and the van of a contract
// that both signed.
class ContractPartyView {
  const ContractPartyView({
    required this.name,
    this.caption,
    this.plate,
    this.status,
  });

  final String name;
  final String? caption;
  final String? plate;
  final ContractStatusView? status;
}

class ContractFirstTripView {
  const ContractFirstTripView({
    required this.day,
    required this.caption,
    this.countdown,
    this.route,
  });

  final String day;
  final String caption;
  final String? countdown;
  final ContractTripRouteView? route;
}

class ContractTripRouteView {
  const ContractTripRouteView({
    required this.leg,
    required this.students,
    required this.school,
  });

  final RouteLeg leg;
  final String students;
  // Null when the trip goes to more than one school.
  final String? school;
}

class ContractPaymentView {
  const ContractPaymentView({required this.amount, required this.dueDay});

  final String amount;
  final String dueDay;
}

class ContractPriceView {
  const ContractPriceView({
    required this.total,
    required this.installments,
    required this.period,
    this.enrollmentFee,
  });

  final String total;
  final String installments;
  final String period;
  final String? enrollmentFee;
}

sealed class ContractRowView {
  const ContractRowView();
}

class ContractPartyRow extends ContractRowView {
  const ContractPartyRow({
    required this.name,
    required this.role,
    required this.opensProfile,
  });

  final String name;
  final String role;
  final bool opensProfile;
}

class ContractStudentRow extends ContractRowView {
  const ContractStudentRow({required this.student, this.caption});

  final ContractStudentView student;
  final String? caption;
}

// The one student already in the header: the row says what it opens.
class ContractScheduleRow extends ContractRowView {
  const ContractScheduleRow(this.student);

  final ContractStudentView student;
}

class ContractVanRow extends ContractRowView {
  const ContractVanRow({required this.model, required this.plate});

  final String model;
  final String plate;
}

class ContractClausesRow extends ContractRowView {
  const ContractClausesRow();
}

class ContractPdfRow extends ContractRowView {
  const ContractPdfRow({
    required this.label,
    this.hint,
    this.isAvailable = true,
  });

  final String label;
  final String? hint;
  final bool isAvailable;
}

class ContractNoteView {
  const ContractNoteView(this.text, {this.icon = Icons.info_outline});

  final String text;
  final IconData icon;
}

class ContractFooterView {
  const ContractFooterView({
    this.primary,
    this.isPrimaryEnabled = true,
    this.secondary,
    this.tertiary,
  });

  final ContractAction? primary;
  final bool isPrimaryEnabled;
  final ContractAction? secondary;
  final ContractAction? tertiary;
}

// What the contract page shows for a state, from top to bottom. A state
// fills only the parts it has.
class ContractPageView {
  const ContractPageView({
    this.isClosable = false,
    this.showsChat = false,
    this.hero,
    this.banner,
    this.closure,
    this.actions = const [],
    this.offersOtherProposals = false,
    this.party,
    this.partyRows = const [],
    this.firstTrip,
    this.payment,
    this.shortcuts = const [],
    this.timeline = const [],
    this.hasTimelineTitle = false,
    this.timelineNote,
    this.price,
    this.facts = const [],
    this.rows = const [],
    this.endNote,
    this.closing,
    this.footer,
  });

  // A page that ends something closes with an X and has no title.
  final bool isClosable;
  final bool showsChat;
  final ContractHeroView? hero;
  final ContractBannerView? banner;
  final ContractClosureView? closure;
  final List<ContractAction> actions;
  final bool offersOtherProposals;
  final ContractPartyView? party;
  final List<ContractRowView> partyRows;
  final ContractFirstTripView? firstTrip;
  final ContractPaymentView? payment;
  final List<ContractAction> shortcuts;
  final List<VanepTimelineEntry> timeline;
  final bool hasTimelineTitle;
  final ContractNoteView? timelineNote;
  // With a price, the rows are in the same card.
  final ContractPriceView? price;
  final List<VanepInfoItem> facts;
  final List<ContractRowView> rows;
  final ContractNoteView? endNote;
  // The red button at the end of the page.
  final ContractAction? closing;
  final ContractFooterView? footer;
}

class ContractPageInput {
  const ContractPageInput({
    required this.l10n,
    required this.contract,
    required this.summary,
    required this.viewer,
    required this.now,
    this.isDocumentSlow = false,
    this.signingPhase = ContractSigningPhase.none,
    this.hasTriedSigning = false,
  });

  final AppLocalizations l10n;
  final Contract contract;
  final ContractSummary? summary;
  final ContractViewer viewer;
  final DateTime now;
  final bool isDocumentSlow;
  final ContractSigningPhase signingPhase;
  final bool hasTriedSigning;

  bool get isClient => viewer == ContractViewer.client;
}
