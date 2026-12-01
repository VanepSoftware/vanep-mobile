import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/media/picked_document.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';

class DocumentUpload extends Equatable {
  const DocumentUpload({
    required this.type,
    required this.file,
    this.vehicleToken,
  });

  final DocumentType type;
  final PickedDocument file;
  final String? vehicleToken;

  @override
  List<Object?> get props => [type, file, vehicleToken];
}
