import 'package:flutter/foundation.dart';

import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';

// Where the van screens lead, given by who owns the navigation.
class ClientVanActions {
  const ClientVanActions({
    required this.onSearchVans,
    required this.onChat,
    required this.onOpenContract,
    required this.onOpenDriverProfile,
    required this.onOpenPersonalData,
    required this.onTalkToVanep,
  });

  final VoidCallback onSearchVans;
  final ValueChanged<ClientVan> onChat;
  final ValueChanged<String> onOpenContract;
  final ValueChanged<String> onOpenDriverProfile;
  final VoidCallback onOpenPersonalData;
  final VoidCallback onTalkToVanep;
}
