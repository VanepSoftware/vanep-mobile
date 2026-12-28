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
    const draft = ProposalAdjustmentDraft(field: ProposalAdjustmentField.other);

    expect(validateProposalAdjustmentDraft(draft.withNote('  ')), {
      ProposalAdjustmentDraftError.noteRequired,
    });
    expect(
      validateProposalAdjustmentDraft(draft.withNote('Sem a taxa?')),
      isEmpty,
    );
  });

  test('the message has up to 500 characters', () {
    final draft = priceAdjustment.withNote('a' * 501);

    expect(validateProposalAdjustmentDraft(draft), {
      ProposalAdjustmentDraftError.noteTooLong,
    });
  });

  test('another subject drops the suggestion and keeps the message', () {
    final draft = priceAdjustment.withNote('Fica melhor assim.');

    expect(draft.withField(ProposalAdjustmentField.price), draft);
    expect(
      draft.withField(ProposalAdjustmentField.installments),
      const ProposalAdjustmentDraft(
        field: ProposalAdjustmentField.installments,
        note: 'Fica melhor assim.',
      ),
    );
  });

  test('a blank message is sent as absent', () {
    expect(priceAdjustment.withNote('   ').noteToSend, isNull);
  });
}
