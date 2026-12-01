import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

void main() {
  test('conflicts are equal only with the same detail', () {
    expect(
      const NegotiationConflictFailure(detail: 'A proposta mudou.'),
      equals(const NegotiationConflictFailure(detail: 'A proposta mudou.')),
    );
    expect(
      const NegotiationConflictFailure(detail: 'A proposta mudou.'),
      isNot(equals(const NegotiationConflictFailure(detail: 'Já existe.'))),
    );
  });

  test('rejections are equal only with the same detail', () {
    expect(
      const NegotiationRejectedFailure(detail: 'Cadastro incompleto.'),
      equals(const NegotiationRejectedFailure(detail: 'Cadastro incompleto.')),
    );
    expect(
      const NegotiationRejectedFailure(detail: 'Cadastro incompleto.'),
      isNot(equals(const NegotiationRejectedFailure(detail: 'Limite.'))),
    );
  });

  test('failures with the same detail differ by the code of the problem', () {
    expect(
      const NegotiationConflictFailure(detail: 'x', code: 'proposal.expired'),
      isNot(equals(const NegotiationConflictFailure(detail: 'x'))),
    );
    expect(
      const NegotiationRejectedFailure(detail: 'x', code: 'a'),
      isNot(equals(const NegotiationRejectedFailure(detail: 'x', code: 'b'))),
    );
    expect(
      const NegotiationInvalidFailure(code: 'proposal.accept.consent_required'),
      isNot(equals(const NegotiationInvalidFailure())),
    );
  });

  test('a conflict and a rejection with the same detail differ', () {
    expect(
      const NegotiationConflictFailure(detail: 'x'),
      isNot(equals(const NegotiationRejectedFailure(detail: 'x'))),
    );
  });

  test('failures without detail are equal by kind', () {
    expect(
      const NegotiationNetworkFailure(),
      equals(const NegotiationNetworkFailure()),
    );
    expect(
      const NegotiationNotFoundFailure(),
      isNot(equals(const NegotiationInvalidFailure())),
    );
    expect(
      const NegotiationUnexpectedFailure(),
      isNot(equals(const NegotiationNetworkFailure())),
    );
  });

  test('a conflict or a missing negotiation means it changed elsewhere', () {
    expect(
      isNegotiationOutdated(const NegotiationConflictFailure(detail: '')),
      isTrue,
    );
    expect(isNegotiationOutdated(const NegotiationNotFoundFailure()), isTrue);
    expect(
      isNegotiationOutdated(const NegotiationRejectedFailure(detail: '')),
      isFalse,
    );
    expect(isNegotiationOutdated(const NegotiationNetworkFailure()), isFalse);
  });

  test('the problem code is read from each coded failure', () {
    expect(
      problemCodeOf(const NegotiationConflictFailure(detail: '', code: 'a')),
      'a',
    );
    expect(
      problemCodeOf(const NegotiationRejectedFailure(detail: '', code: 'b')),
      'b',
    );
    expect(problemCodeOf(const NegotiationInvalidFailure(code: 'c')), 'c');
    expect(problemCodeOf(const NegotiationNotFoundFailure()), '');
  });
}
