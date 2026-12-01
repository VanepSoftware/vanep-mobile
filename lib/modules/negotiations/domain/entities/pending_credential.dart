import 'package:vanep_mobile/core/domain/document_type.dart';

abstract class PendingCredential {
  DocumentType get requirement;

  bool get inReview;
}
