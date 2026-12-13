import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

import '../push_notifications_fixtures.dart';

void main() {
  group('targetFromUri', () {
    test('maps every deeplink route to its target', () {
      final expected = <String, PushNavigationTarget>{
        '/deeplink/convite/ABC123': const FamilyInvitePushTarget(
          code: 'ABC123',
        ),
        '/deeplink/conversas/conv-1': const ChatPushTarget(
          conversationToken: 'conv-1',
          counterpartName: '',
        ),
        '/deeplink/solicitacoes/req-1': const ServiceRequestPushTarget(
          requestToken: 'req-1',
        ),
        '/deeplink/propostas/prop-1': const ProposalPushTarget(
          proposalToken: 'prop-1',
        ),
        '/deeplink/contratos/contract-1': const ContractPushTarget(
          contractToken: 'contract-1',
        ),
        '/deeplink/motorista/cadastro': const DriverStatusPushTarget(),
        '/deeplink/motorista/documentos': const DriverDocumentsPushTarget(),
        '/deeplink/home': const HomePushTarget(),
      };
      for (final MapEntry(key: path, value: target) in expected.entries) {
        expect(
          deeplinkTargetResolver.targetFromUri(deeplinkUri(path)),
          target,
          reason: path,
        );
      }
    });

    test('accepts the older family invite link and a trailing slash', () {
      expect(
        deeplinkTargetResolver.targetFromUri(deeplinkUri('/convite/ABC123')),
        const FamilyInvitePushTarget(code: 'ABC123'),
      );
      expect(
        deeplinkTargetResolver.targetFromUri(
          deeplinkUri('/deeplink/propostas/prop-1/'),
        ),
        const ProposalPushTarget(proposalToken: 'prop-1'),
      );
    });

    test('opens home for an unknown or incomplete route under /deeplink', () {
      for (final path in [
        '/deeplink',
        // The assistant's home already shows the pending invite.
        '/deeplink/convite-assistente',
        '/deeplink/propostas',
        '/deeplink/desconhecida/x',
        '/deeplink/motorista/outra',
        '/deeplink/propostas/prop-1/extra',
      ]) {
        expect(
          deeplinkTargetResolver.targetFromUri(deeplinkUri(path)),
          const HomePushTarget(),
          reason: path,
        );
      }
    });

    test(
      'ignores links of another host, another scheme or outside /deeplink',
      () {
        for (final link in [
          'https://vanep.com.br/deeplink/propostas/prop-1',
          'https://www.vanep.com.br.evil.com/deeplink/propostas/prop-1',
          'http://www.vanep.com.br/deeplink/propostas/prop-1',
          'vanep://deeplink/propostas/prop-1',
          'https://www.vanep.com.br/termos',
          'https://www.vanep.com.br/convite',
        ]) {
          expect(
            deeplinkTargetResolver.targetFromUri(Uri.parse(link)),
            isNull,
            reason: link,
          );
        }
      },
    );
  });

  group('targetFromData', () {
    test(
      'navigates by the deeplink and keeps the counterpart name of a chat',
      () {
        expect(
          deeplinkTargetResolver.targetFromData(chatPushDataWithDeeplink),
          chatPushTarget,
        );
      },
    );

    test('navigates by the deeplink over the type', () {
      expect(
        deeplinkTargetResolver.targetFromData(const {
          'type': 'PROPOSAL_ACCEPTED',
          'proposalToken': 'prop-1',
          'deeplink': 'https://www.vanep.com.br/deeplink/contratos/contract-1',
        }),
        const ContractPushTarget(contractToken: 'contract-1'),
      );
    });

    test('falls back to the type without a deeplink or with a foreign one', () {
      expect(
        deeplinkTargetResolver.targetFromData(const {
          'type': 'PROPOSAL_RECEIVED',
          'proposalToken': 'prop-1',
          'deeplink': 'https://evil.com/deeplink/home',
        }),
        const ProposalPushTarget(proposalToken: 'prop-1'),
      );
      expect(
        deeplinkTargetResolver.targetFromData(chatPushData),
        chatPushTarget,
      );
      expect(deeplinkTargetResolver.targetFromData(const {}), isNull);
    });

    test('falls back to the type for a route this app does not know', () {
      expect(
        deeplinkTargetResolver.targetFromData(const {
          'type': 'CONTRACT_SIGNED',
          'contractToken': 'contract-1',
          'deeplink': 'https://www.vanep.com.br/deeplink/contratos/contract-1/assinatura',
        }),
        const ContractPushTarget(contractToken: 'contract-1'),
      );
    });

    test('opens home for an unknown route whose type is unknown too', () {
      expect(
        deeplinkTargetResolver.targetFromData(const {
          'type': 'SOMETHING_NEW',
          'deeplink': 'https://www.vanep.com.br/deeplink/novidade/x',
        }),
        const HomePushTarget(),
      );
    });
  });
}
