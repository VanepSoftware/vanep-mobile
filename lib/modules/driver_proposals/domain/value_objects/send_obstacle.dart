import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

// What the driver has to solve before the proposal can go.
sealed class SendObstacle extends Equatable {
  const SendObstacle();

  @override
  List<Object?> get props => const [];
}

final class MissingVan extends SendObstacle {
  const MissingVan();
}

final class MissingPersonalAddress extends SendObstacle {
  const MissingPersonalAddress();
}

final class BlockedDocuments extends SendObstacle {
  const BlockedDocuments(this.documents);

  // Empty when the back refused the documents without naming them.
  final List<BlockedDocument> documents;

  bool get areAllExpired =>
      documents.isNotEmpty &&
      documents.every(
        (document) => document.situation == DocumentSituation.expired,
      );

  @override
  List<Object?> get props => [documents];
}

class BlockedDocument extends Equatable {
  const BlockedDocument({
    required this.type,
    this.situation,
    this.expiredOn,
    this.van,
  });

  BlockedDocument.ofIssue(CredentialIssue issue, {this.van})
    : type = issue.type,
      situation = issue.situation,
      expiredOn = issue.expiredOn;

  final DocumentType type;

  final DocumentSituation? situation;

  final DateTime? expiredOn;

  // Null for the driver's own documents.
  final DriverVan? van;

  @override
  List<Object?> get props => [type, situation, expiredOn, van];
}
