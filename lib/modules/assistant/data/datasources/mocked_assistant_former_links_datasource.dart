import 'package:vanep_mobile/modules/assistant/domain/entities/assistant_van.dart';
import 'package:vanep_mobile/modules/assistant/domain/value_objects/assistant_former_link.dart';

abstract class AssistantFormerLinksDataSource {
  Future<List<AssistantFormerLink>> findFormerLinks();
}

// TODO(VAN-69): mocked former links from the prototype. The API only exposes
// the count (formerLinkCount on GET /api/assistants/me); the list needs a new
// endpoint. Delete this class and its registration in assistant_container.dart
// when it is wired.
class MockedAssistantFormerLinksDataSource
    implements AssistantFormerLinksDataSource {
  const MockedAssistantFormerLinksDataSource({this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  Future<List<AssistantFormerLink>> findFormerLinks() async {
    final now = clock();
    return [
      AssistantFormerLink(
        van: const AssistantVan(
          token: 'mock-van-renata',
          driverToken: 'mock-driver-renata',
          driverName: 'Renata Alves',
          plate: 'JKL3M45',
          model: 'Master',
          shift: 'MORNING',
        ),
        joinedAt: DateTime(now.year, 2, 3),
        endedAt: DateTime(now.year, 7, 31),
      ),
    ];
  }
}
