import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/domain/document_type.dart';

sealed class NegotiationFailure extends Equatable {
  const NegotiationFailure();

  @override
  List<Object?> get props => const [];
}

final class NegotiationNetworkFailure extends NegotiationFailure {
  const NegotiationNetworkFailure();
}

final class NegotiationNotFoundFailure extends NegotiationFailure {
  const NegotiationNotFoundFailure();
}

final class NegotiationConflictFailure extends NegotiationFailure {
  const NegotiationConflictFailure({required this.detail, this.code = ''});

  final String detail;

  final String code;

  @override
  List<Object?> get props => [detail, code];
}

final class NegotiationRejectedFailure extends NegotiationFailure {
  const NegotiationRejectedFailure({
    required this.detail,
    this.code = '',
    this.failedCredentials = const [],
  });

  final String detail;

  final String code;

  final List<DocumentType> failedCredentials;

  @override
  List<Object?> get props => [detail, code, failedCredentials];
}

final class NegotiationInvalidFailure extends NegotiationFailure {
  const NegotiationInvalidFailure({this.code = ''});

  final String code;

  @override
  List<Object?> get props => [code];
}

final class NegotiationUnexpectedFailure extends NegotiationFailure {
  const NegotiationUnexpectedFailure();
}

bool isNegotiationOutdated(NegotiationFailure failure) {
  return failure is NegotiationConflictFailure ||
      failure is NegotiationNotFoundFailure;
}

String problemCodeOf(NegotiationFailure failure) {
  return switch (failure) {
    NegotiationConflictFailure(:final code) ||
    NegotiationRejectedFailure(:final code) ||
    NegotiationInvalidFailure(:final code) => code,
    _ => '',
  };
}
