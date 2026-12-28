import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';

void main() {
  const price = PriceSuggestion(installmentAmountCents: 29000);

  const priceAdjustment = ProposalAdjustmentDraft(
    field: ProposalAdjustmentField.price,
    suggestion: price,
  );

  test('a subject with its suggestion is valid without a message', () {
    expect(validateProposalAdjustmentDraft(priceAdjustment), isEmpty);
  });

  test('the subject is required', () {
    expect(validateProposalAdjustmentDraft(const ProposalAdjustmentDraft()), {
      ProposalAdjustmentDraftError.fieldRequired,
    });
  });

  test('a subject with only a message still needs its suggestion', () {
    const draft = ProposalAdjustmentDraft(
      field: ProposalAdjustmentField.schedule,
      note: 'Pode buscar 10 min antes?',
    );

    expect(validateProposalAdjustmentDraft(draft), {
      ProposalAdjustmentDraftError.suggestionRequired,
    });
  });

  test('the suggestion of another subject does not count', () {
    const draft = ProposalAdjustmentDraft(
      field: ProposalAdjustmentField.installments,
      suggestion: price,
    );

    expect(validateProposalAdjustmentDraft(draft), {
      ProposalAdjustmentDraftError.suggestionRequired,
    });
  });

  test('"other" needs only the message', () {
    ProposalAdjustmentDraft otherWith(String note) => ProposalAdjustmentDraft(
      field: ProposalAdjustmentField.other,
      note: note,
    );

    expect(validateProposalAdjustmentDraft(otherWith('  ')), {
      ProposalAdjustmentDraftError.noteRequired,
    });
    expect(validateProposalAdjustmentDraft(otherWith('Sem a taxa?')), isEmpty);
  });

  ProposalAdjustmentDraft priceWith(String note) => ProposalAdjustmentDraft(
    field: ProposalAdjustmentField.price,
    suggestion: price,
    note: note,
  );

  test('the message has up to 500 characters', () {
    expect(validateProposalAdjustmentDraft(priceWith('a' * 501)), {
      ProposalAdjustmentDraftError.noteTooLong,
    });
  });

  test('a blank message is sent as absent', () {
    expect(priceWith('   ').noteToSend, isNull);
  });
}
