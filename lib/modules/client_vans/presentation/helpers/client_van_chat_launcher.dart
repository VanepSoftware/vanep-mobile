import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_state.dart';

Future<Conversation?> resolveConversationForClientVan(
  BuildContext context,
  ClientVan van,
) async {
  if (van.driver.token.isEmpty) return null;

  ConversationsInboxCubit? inboxCubit;
  try {
    inboxCubit = context.read<ConversationsInboxCubit>();
  } catch (_) {}

  if (inboxCubit == null) return null;

  if (inboxCubit.state.status != ConversationsInboxStatus.ready) {
    await inboxCubit.loadConversations();
  }

  final matched = _findMatchingConversation(
    inboxCubit.state.conversations,
    van.driver.token,
  );
  if (matched != null) return matched;

  await inboxCubit.loadConversations();
  return _findMatchingConversation(
    inboxCubit.state.conversations,
    van.driver.token,
  );
}

Conversation? _findMatchingConversation(
  List<Conversation> conversations,
  String driverToken,
) {
  for (final conv in conversations) {
    if (conv.driverToken == driverToken) {
      return conv;
    }
  }
  return null;
}
