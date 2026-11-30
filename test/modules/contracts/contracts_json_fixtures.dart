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
  List<Map<String, Object?>>? items,
  Map<String, Object?>? document = const {
    'status': 'READY',
    'templateType': 'CONTRACT',
    'templateVersion': 1,
    'pdfSha256':
        'aa3c24bb5956daf10fd8edb9fe1a75608a16549d86eb8fa7c4c974b61b23d209',
    'generatedAt': '2026-11-28T07:54:45.996817Z',
  },
}) {
  return {
    'token': token,
    'clientDriverToken': '9a4dc49e06c545e1b99ab2f6f',
    'clientToken': 'c42b68bd9f844054ac3c137b8',
    'clientName': 'Fernanda Dias',
    'driverToken': '31f71888947b488a8b6e1bfc8',
    'driverName': 'Helena Costa',
    'vehicleToken': vehicleToken,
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
    'createdAt': '2026-11-28T07:54:45.990618Z',
    'updatedAt': '2026-11-28T07:54:45.990618Z',
  };
}

Map<String, Object?> contractSummaryJson({Object? enrollmentFee = 100.0}) {
  return {
    'driverName': 'Helena Costa',
    'vehicle': {'plate': 'VAN3C45', 'model': 'Ducato Minibus'},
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
