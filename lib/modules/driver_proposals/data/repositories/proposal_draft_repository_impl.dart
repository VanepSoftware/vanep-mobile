import 'package:flutter/foundation.dart';

import 'package:vanep_mobile/modules/driver_proposals/data/datasources/proposal_draft_local_datasource.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/dtos/proposal_conditions_dto.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/dtos/proposal_draft_dto.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/repositories/proposal_draft_repository.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

class ProposalDraftRepositoryImpl implements ProposalDraftRepository {
  const ProposalDraftRepositoryImpl(this.localDataSource);

  final ProposalDraftLocalDataSource localDataSource;

  @override
  Future<ProposalDraft?> findDraft(
    DriverServiceRequest request, {
    String? previousProposalToken,
  }) async {
    final saved = await guardStorage(
      () => localDataSource.readDraft(request.token),
    );
    final draft = saved?.previousProposalToken == previousProposalToken
        ? saved?.restoreOver(ProposalDraft.fromRequest(request))
        : null;
    if (draft == null) await removeDraft(request.token);
    return draft;
  }

  @override
  Future<void> saveDraft(ProposalDraft draft, {String? previousProposalToken}) {
    return guardStorage(
      () => localDataSource.writeDraft(
        draft.serviceRequestToken,
        ProposalDraftDto.ofDraft(
          draft,
          previousProposalToken: previousProposalToken,
        ),
      ),
    );
  }

  @override
  Future<void> removeDraft(String requestToken) =>
      guardStorage(() => localDataSource.removeDraft(requestToken));

  @override
  Future<ProposalConditions?> findDefaultConditions() async {
    final saved = await guardStorage(localDataSource.readConditions);
    return saved?.toConditions();
  }

  @override
  Future<void> saveDefaultConditions(ProposalConditions conditions) {
    return guardStorage(
      () => localDataSource.writeConditions(
        ProposalConditionsDto.ofConditions(conditions),
      ),
    );
  }

  @override
  Future<void> removeDefaultConditions() =>
      guardStorage(localDataSource.removeConditions);

  // A draft written by an older version of the app may not be readable: any
  // error, including a cast error, means there is nothing kept.
  Future<T?> guardStorage<T>(Future<T> Function() access) async {
    try {
      return await access();
    } catch (error) {
      debugPrint('Proposal draft storage failed: ${error.runtimeType}');
      return null;
    }
  }
}
