import 'package:equatable/equatable.dart';

class ContractPdf extends Equatable {
  const ContractPdf({required this.path, required this.fileName});

  final String path;

  final String fileName;

  @override
  List<Object?> get props => [path, fileName];
}
