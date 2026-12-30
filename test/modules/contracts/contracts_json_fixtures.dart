// Copied from the local back (VAN-31/6-document-http, seed client fernanda.dias).
Map<String, Object?> contractItemJson({
  String dependentName = 'Pedro Dias',
  Object? pickupComplement,
}) {
  return {
    'token': '752d8c74324542ee8e760e968',
    'dependentToken': '83b7943131fb4404bb5063b62',
    'dependentName': dependentName,
    'schoolToken': 'acd46a5aff6e4fdaa42518e6a',
    'schoolName': 'Escola Municipal Seed',
    'pickupZipCode': '01001000',
    'pickupStreet': 'Rua das Acácias',
    'pickupNumber': '250',
    'pickupComplement': pickupComplement,
    'pickupNeighborhood': 'Centro',
    'pickupCityToken': '7fac451bc2ab4fb9959c9c111',
    'pickupCityName': 'São Paulo',
    'slots': [
      {
        'weekday': 'MONDAY',
        'leg': 'OUTBOUND',
        'shift': 'MORNING',
        'pickupTime': '06:40:00',
      },
      {
        'weekday': 'MONDAY',
        'leg': 'RETURN',
        'shift': 'AFTERNOON',
        'pickupTime': '12:10:00',
      },
    ],
  };
}

Map<String, Object?> contractJson({
  String token = '0e469d1279bb4276bfa3acbf9',
  String status = 'AWAITING_SIGNATURES',
  String? vehicleToken = '4ef93a4bf03846b6a3c4dd150',
  Map<String, Object?>? vehicle = contractVehicleJson,
  String? clientPhone,
  String? closedAt,
  List<Map<String, Object?>>? items,
  Map<String, Object?>? document = const {
    'status': 'READY',
    'templateType': 'CONTRACT',
    'templateVersion': 1,
    'pdfSha256':
        'aa3c24bb5956daf10fd8edb9fe1a75608a16549d86eb8fa7c4c974b61b23d209',
    'generatedAt': '2026-11-28T07:54:45.996817Z',
  },
  Map<String, Object?>? signature = awaitingClientSignatureJson,
}) {
  return {
    'token': token,
    'clientDriverToken': '9a4dc49e06c545e1b99ab2f6f',
    'clientToken': 'c42b68bd9f844054ac3c137b8',
    'clientName': 'Fernanda Dias',
    'clientPhone': clientPhone,
    'driverToken': '31f71888947b488a8b6e1bfc8',
    'driverName': 'Helena Costa',
    'driverDisplayName': 'Trans Vans',
    'vehicleToken': vehicleToken,
    'vehicle': vehicle,
    'status': status,
    'startsOn': '2026-12-01',
    'endsOn': '2027-09-30',
    'totalAmount': 4200.0,
    'installments': 10,
    'installmentAmount': 420.0,
    'lastInstallmentAmount': 420.0,
    'dueDay': 5,
    'items': items ?? [contractItemJson()],
    'document': document,
    'signature': signature,
    'closedAt': closedAt,
    'createdAt': '2026-11-28T07:54:45.990618Z',
    'updatedAt': '2026-11-28T07:54:45.990618Z',
  };
}

// Shaped like ContractVehicleResponseDTO of the back (VAN-154).
const contractVehicleJson = <String, Object?>{
  'plate': 'SDF4E21',
  'brand': 'Mercedes-Benz',
  'model': 'Sprinter 415',
  'manufactureYear': 2019,
  'color': 'Branca',
  'photoFront': '/api/vehicles/photos/front.jpg',
  'photoSide': null,
};

// Shaped like ContractSignatureResponseDTO of the back (VAN-32/7).
const awaitingClientSignatureJson = <String, Object?>{
  'status': 'AWAITING_CLIENT',
  'sendFailureCode': null,
  'sentAt': '2026-12-03T13:10:02.418Z',
  'clientSignedAt': null,
  'driverSignedAt': null,
  'deadlineAt': '2026-12-05T13:10:02.418Z',
  'signedPdfSha256': null,
  'cancelReason': null,
  'refusalReason': null,
  'refusalNote': null,
};

const signedSignatureJson = <String, Object?>{
  'status': 'SIGNED',
  'sendFailureCode': null,
  'sentAt': '2026-12-03T13:10:02.418Z',
  'clientSignedAt': '2026-12-03T18:10:44.120Z',
  'driverSignedAt': '2026-12-04T11:42:09.731Z',
  'deadlineAt': null,
  'signedPdfSha256':
      '5f1d3c0e9b8a4b7f2c6d1e0a9f8b7c6d5e4f3a2b1c0d9e8f7a6b5c4d3e2f1a0b',
  'cancelReason': null,
  'refusalReason': null,
  'refusalNote': null,
};

const sendFailedInvalidEmailSignatureJson = <String, Object?>{
  'status': 'SEND_FAILED',
  'sendFailureCode': 'INVALID_SIGNER_EMAIL',
  'sentAt': null,
  'clientSignedAt': null,
  'driverSignedAt': null,
  'deadlineAt': null,
  'signedPdfSha256': null,
  'cancelReason': null,
  'refusalReason': null,
  'refusalNote': null,
};

const sendFailedGenericSignatureJson = <String, Object?>{
  'status': 'SEND_FAILED',
  'sendFailureCode': null,
  'sentAt': null,
  'clientSignedAt': null,
  'driverSignedAt': null,
  'deadlineAt': null,
  'signedPdfSha256': null,
  'cancelReason': null,
  'refusalReason': null,
  'refusalNote': null,
};

Map<String, Object?> contractSummaryJson({Object? enrollmentFee = 100.0}) {
  return {
    'driverName': 'Helena Costa',
    'items': [
      {
        'dependentName': 'Pedro Dias',
        'schoolName': 'Escola Municipal Seed',
        'weekdays': ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY'],
      },
    ],
    'startsOn': '2026-12-01',
    'endsOn': '2027-09-30',
    'totalAmount': 4200.0,
    'installments': 10,
    'installmentAmount': 420.0,
    'lastInstallmentAmount': 420.0,
    'dueDay': 5,
    'enrollmentFee': enrollmentFee,
    'clauses': [
      {
        'key': 'INSTALLMENTS',
        'title': 'Parcelas',
        'text':
            'As parcelas dividem o preço de todo o período: você paga também '
            'nos meses de férias, e as faltas do aluno não dão desconto.',
      },
      {
        'key': 'LATE_PAYMENT',
        'title': 'Atraso no pagamento',
        'text':
            'A parcela paga depois do vencimento tem multa de 2% e juros de 1% '
            'ao mês, proporcionais aos dias de atraso.',
      },
      {
        'key': 'CANCELLATION',
        'title': 'Cancelamento',
        'text': 'Qualquer parte pode cancelar com 30 dias de aviso.',
      },
      {
        'key': 'ADJUSTMENT',
        'title': 'Reajuste',
        'text': 'O preço é fixo durante todo o contrato e não é reajustado.',
      },
      {
        'key': 'WITHDRAWAL',
        'title': 'Arrependimento',
        'text': 'Você pode desistir em até 7 dias depois de assinar.',
      },
      {
        'key': 'ENROLLMENT_FEE',
        'title': 'Taxa de reserva',
        'text': 'A taxa de reserva garante a vaga.',
      },
    ],
  };
}

Map<String, Object?> documentJson({
  String status = 'READY',
  String? pdfSha256 =
      'aa3c24bb5956daf10fd8edb9fe1a75608a16549d86eb8fa7c4c974b61b23d209',
}) {
  return {
    'status': status,
    'templateType': 'CONTRACT',
    'templateVersion': 1,
    'pdfSha256': pdfSha256,
    'generatedAt': '2026-11-28T07:54:45.996817Z',
  };
}

Map<String, Object?> contractListItemJson({
  String token = 'c1',
  String status = 'AWAITING_SIGNATURES',
  List<Object?> dependentNames = const ['Ana Mendes', 'Pedro Mendes'],
  Map<String, Object?>? signature = const {
    'status': 'AWAITING_DRIVER',
    'deadlineAt': '2026-12-14T18:00:00Z',
    'cancelReason': null,
  },
  String? closedAt,
}) {
  return {
    'token': token,
    'status': status,
    'clientName': 'Carla Mendes',
    'driverName': 'João Pedro',
    'dependentNames': dependentNames,
    'startsOn': '2027-02-01',
    'endsOn': '2027-12-17',
    'signature': signature,
    'closedAt': closedAt,
  };
}

Map<String, Object?> contractListPageJson(
  List<Map<String, Object?>> content, {
  bool last = true,
  int? totalElements,
}) {
  return {
    'content': content,
    'last': last,
    'totalElements': totalElements ?? content.length,
    'number': 0,
    'size': 20,
  };
}
