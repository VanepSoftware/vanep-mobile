import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

import '../client_proposals_fixtures.dart';

void main() {
  final today = testProposalsNow;
  final empty = ProposalAdjustmentForm.of(
    testVersion2,
    testProposalForSiblings,
  );

  ProposalAdjustmentForm formFor(ProposalAdjustmentField field) =>
      empty.copyWith(field: field);

  test('nothing chosen cannot be sent', () {
    expect(empty.canBeSentOn(today), isFalse);
  });

  test('the price needs an amount other than the one of today', () {
    final form = formFor(ProposalAdjustmentField.price);
    ProposalAdjustmentForm withCents(int? cents) =>
        form.copyWith(installmentAmountCents: () => cents);

    expect(form.canBeSentOn(today), isFalse);
    expect(withCents(30000).canBeSentOn(today), isFalse);
    expect(withCents(29000).canBeSentOn(today), isTrue);
    expect(withCents(29000).withoutAmount.canBeSentOn(today), isFalse);
    expect(
      withCents(29000).suggestion,
      const PriceSuggestion(installmentAmountCents: 29000),
    );
  });

  test('the installments start equal to today and have to change', () {
    final form = formFor(ProposalAdjustmentField.installments);

    expect(form.installments, 12);
    expect(form.canBeSentOn(today), isFalse);
    expect(form.copyWith(installments: 10).canBeSentOn(today), isTrue);
  });

  group('the week', () {
    final form = formFor(ProposalAdjustmentField.schedule);
    final ana = form.weeks.first;

    test('starts equal to the proposal and has nothing to send', () {
      expect(form.changedWeeks, isEmpty);
      expect(form.canBeSentOn(today), isFalse);
    });

    test('sends only the student that changed, with the whole week', () {
      final changed = form.withWeek(
        ana.withLeg(Weekday.friday, RouteLeg.homebound, enabled: false),
      );

      expect(changed.canBeSentOn(today), isTrue);
      final suggestion = changed.suggestion! as ScheduleSuggestion;
      expect(suggestion.students.single.dependentToken, testAna.token);
      expect(suggestion.students.single.slots, hasLength(9));
    });

    test('a change undone has nothing to send', () {
      final time = ana.timeOf(Weekday.friday, RouteLeg.homebound)!;
      final undone = ana
          .withTime(
            Weekday.friday,
            RouteLeg.homebound,
            const ClockTime(hour: 9, minute: 0),
          )
          .withTime(Weekday.friday, RouteLeg.homebound, time);

      expect(form.withWeek(undone).canBeSentOn(today), isFalse);
    });

    test('every student keeps a leg and every leg has a time', () {
      final withoutLegs = form.withWeek(ana.withWeek(const []));
      final withoutTime = form.withWeek(
        ana
            .withLeg(Weekday.friday, RouteLeg.homebound, enabled: false)
            .withLeg(Weekday.friday, RouteLeg.homebound, enabled: true),
      );

      expect(withoutLegs.hasStudentWithoutLeg, isTrue);
      expect(withoutLegs.canBeSentOn(today), isFalse);
      expect(withoutTime.canBeSentOn(today), isFalse);
    });

    test('a student that is not in the proposal has no week', () {
      final onlyLucas = ProposalAdjustmentForm.of(
        testVersion2,
        testRequestForLucas,
      );

      expect(onlyLucas.weeks, isEmpty);
    });
  });

  test('the period has to change and be valid', () {
    final form = formFor(ProposalAdjustmentField.period);

    expect(form.canBeSentOn(today), isFalse);
    expect(
      form.copyWith(endsOn: DateTime(2027, 11, 30)).canBeSentOn(today),
      isTrue,
    );
    final reversed = form.copyWith(endsOn: DateTime(2027, 2, 1));
    expect(reversed.canBeSentOn(today), isFalse);
    expect(reversed.periodErrorsOn(today), {
      ProposalDraftError.endNotAfterStart,
    });
  });

  test('"other" needs the message and has no suggestion', () {
    final form = formFor(ProposalAdjustmentField.other);

    expect(form.canBeSentOn(today), isFalse);
    expect(form.copyWith(note: '  ').canBeSentOn(today), isFalse);
    expect(form.copyWith(note: 'Sem a taxa?').canBeSentOn(today), isTrue);
    expect(form.suggestion, isNull);
  });

  test('another field keeps what was filled in and sends only its own', () {
    final form = formFor(ProposalAdjustmentField.price)
        .copyWith(installmentAmountCents: () => 29000)
        .copyWith(
          field: ProposalAdjustmentField.installments,
          installments: 10,
        );

    expect(form.installmentAmountCents, 29000);
    expect(form.suggestion, const InstallmentsSuggestion(installments: 10));
  });
}

extension on ProposalAdjustmentForm {
  ProposalAdjustmentForm get withoutAmount =>
      copyWith(installmentAmountCents: () => null);
}
