part of 'special_chat_bloc.dart';

sealed class SpecialChatEvent extends Equatable {
  const SpecialChatEvent();

  @override
  List<Object> get props => [];
}

final class SpecialChatListenToGlobalSync extends SpecialChatEvent {}

final class SpecialChatListenToNotifications extends SpecialChatEvent {}

final class SpecialChatSetLastConsulted extends SpecialChatEvent {
  final bool warnBackend;
  const SpecialChatSetLastConsulted({required this.warnBackend});
}

final class SpecialChatSetIntroMessages extends SpecialChatEvent {
  final List<SpecialMessage> messages;
  const SpecialChatSetIntroMessages(this.messages);
}

final class SpecialChatSendFeedback extends SpecialChatEvent {
  final String text;
  const SpecialChatSendFeedback(this.text);
}
