import 'dart:async';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../modules/negotiations/negotiations_fixtures.dart';

class PendingProposalLookups {
  final lookups = <String, Completer<Result<NegotiationFailure, Proposal>>>{};

  Future<Result<NegotiationFailure, Proposal>> find(String proposalToken) {
    return lookups.putIfAbsent(proposalToken, Completer.new).future;
  }

  void resolve(String proposalToken, {required String requestToken}) {
    lookups[proposalToken]!.complete(
      Ok(TestProposal(token: proposalToken, serviceRequestToken: requestToken)),
    );
  }

  void fail(String proposalToken, NegotiationFailure failure) {
    lookups[proposalToken]!.complete(Err(failure));
  }
}
