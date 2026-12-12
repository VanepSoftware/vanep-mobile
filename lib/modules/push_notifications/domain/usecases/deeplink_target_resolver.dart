import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

const pushDeeplinkKey = 'deeplink';

const deeplinkPathPrefix = 'deeplink';

const legacyFamilyInvitePath = 'convite';

class DeeplinkTargetResolver {
  const DeeplinkTargetResolver({required this.expectedHost});

  final String expectedHost;

  /// A push or notification navigates by its `deeplink`; `type` is the
  /// fallback for data sent before the API started sending links.
  PushNavigationTarget? targetFromData(Map<String, Object?> data) {
    final link = Uri.tryParse(readPushString(data, pushDeeplinkKey));
    final target = link == null ? null : targetFromUri(link);
    if (target is ChatPushTarget) return withCounterpartName(target, data);
    return target ?? pushNavigationTargetFrom(data);
  }

  /// Only `https` links of the app's own host are accepted: anyone can send a
  /// link, and the app must never navigate on a lookalike host.
  PushNavigationTarget? targetFromUri(Uri uri) {
    if (uri.scheme != 'https' || uri.host != expectedHost) return null;
    final segments = uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (segments.length == 2 && segments.first == legacyFamilyInvitePath) {
      return FamilyInvitePushTarget(code: segments.last);
    }
    if (segments.isEmpty || segments.first != deeplinkPathPrefix) return null;
    return targetFromRoute(segments.skip(1).toList()) ?? const HomePushTarget();
  }

  PushNavigationTarget? targetFromRoute(List<String> route) {
    if (route.length != 2) return null;
    final [section, value] = route;
    return switch (section) {
      'convite' => FamilyInvitePushTarget(code: value),
      'convite-assistente' => AssistantInvitePushTarget(code: value),
      'conversas' => ChatPushTarget(
        conversationToken: value,
        counterpartName: '',
      ),
      'solicitacoes' => ServiceRequestPushTarget(requestToken: value),
      'propostas' => ProposalPushTarget(proposalToken: value),
      'contratos' => ContractPushTarget(contractToken: value),
      'motorista' when value == 'cadastro' => const DriverStatusPushTarget(),
      'motorista' when value == 'documentos' =>
        const DriverDocumentsPushTarget(),
      _ => null,
    };
  }

  ChatPushTarget withCounterpartName(
    ChatPushTarget target,
    Map<String, Object?> data,
  ) {
    return ChatPushTarget(
      conversationToken: target.conversationToken,
      counterpartName: readPushString(data, pushCounterpartNameKey),
    );
  }
}
