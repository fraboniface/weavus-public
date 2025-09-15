import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/chats/chats.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

const int numSpecialMessages = 5;

/// Widget representing a chat page/tab of event [eventId].
class SpecialChat extends StatefulWidget {
  const SpecialChat({super.key});

  @override
  State<SpecialChat> createState() => _SpecialChatState();
}

class _SpecialChatState extends State<SpecialChat> {
  late SpecialChatBloc _bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bloc = context.read<SpecialChatBloc>();
      _bloc.add(const SpecialChatSetLastConsulted(warnBackend: false));
      final user = context.read<UsersBloc>().state.currentUser;
      if (user != null && _bloc.state.intro.length < numSpecialMessages) {
        final loc = AppLocalizations.of(context)!;
        final introMessages = [
          SpecialMessage(
              text: loc.introMessage1,
              sentAt: user.createdAt,
              category: SpecialMessageType.intro),
          SpecialMessage(
              text: loc.introMessage2,
              sentAt: user.createdAt.add(const Duration(seconds: 1)),
              category: SpecialMessageType.intro),
          SpecialMessage(
              text: loc.introMessage3,
              sentAt: user.createdAt.add(const Duration(seconds: 2)),
              category: SpecialMessageType.intro),
          SpecialMessage(
              text: loc.introMessage4,
              sentAt: user.createdAt.add(const Duration(seconds: 3)),
              category: SpecialMessageType.intro),
          SpecialMessage(
              text: loc.introMessage5,
              sentAt: user.createdAt.add(const Duration(seconds: 4)),
              category: SpecialMessageType.intro),
        ];
        _bloc.add(SpecialChatSetIntroMessages(introMessages));
      }
    });
  }

  @override
  void dispose() {
    _bloc.add(const SpecialChatSetLastConsulted(warnBackend: true));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final currentUserId = context.read<UsersBloc>().userId!;
    return BlocConsumer<SpecialChatBloc, SpecialChatState>(
        listenWhen: (previous, current) =>
            current.errorCounter > previous.errorCounter,
        listener: (context, state) {
          showErrorSnackBar(
              AppLocalizations.of(context)!.messageTransmissionError,
              ScaffoldMessenger.of(context),
              colors);
        },
        buildWhen: (previous, current) => previous.messages != current.messages,
        builder: (context, state) => Scaffold(
            appBar: AppBar(title: const Text('Weavus')),
            body: ChatTheme(
                theme: Theme.of(context),
                authorBoxColor: colors.primary,
                authorTextColor: colors.onPrimary,
                authorLinkColor: colors.primaryContainer,
                child: ChatView(
                  messages: state.messages
                      .map((m) => m.toChat(currentUserId))
                      .toList(),
                  inputWidget: const CustomMessageInput(),
                ))));
  }
}
