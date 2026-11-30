import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';

// notReady: the back answered that the PDF is not finished (an old screen),
// which is not a connection failure.
enum ContractDocumentStatus { initial, loading, ready, failed, notReady }

// What a PDF page tells the contract detail when it closes by itself.
enum ContractDocumentExit { notReady }

class ContractDocumentState extends Equatable {
  const ContractDocumentState({
    this.status = ContractDocumentStatus.initial,
    this.pdf,
  });

  final ContractDocumentStatus status;

  final ContractPdf? pdf;

  @override
  List<Object?> get props => [status, pdf];
}

class ContractDocumentCubit extends Cubit<ContractDocumentState> {
  ContractDocumentCubit({
    required this.contractToken,
    required this.version,
    required this.downloadContractDocument,
  }) : super(const ContractDocumentState());

  final String contractToken;

  final String version;

  final DownloadContractDocument downloadContractDocument;

  Future<void> load() async {
    emit(const ContractDocumentState(status: ContractDocumentStatus.loading));
    final result = await downloadContractDocument(
      contractToken,
      version: version,
    );
    if (isClosed) return;
    emit(switch (result) {
      Ok(value: final pdf) => ContractDocumentState(
        status: ContractDocumentStatus.ready,
        pdf: pdf,
      ),
      Err(error: ContractFailure.documentNotReady) =>
        const ContractDocumentState(status: ContractDocumentStatus.notReady),
      Err() => const ContractDocumentState(
        status: ContractDocumentStatus.failed,
      ),
    });
  }
}
