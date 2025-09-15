part of 'special_chat_bloc.dart';

class SpecialChatState extends Equatable {
  const SpecialChatState(
      {this.intro = const [],
      this.remote = const [],
      this.errorCounter = 0,
      this.lastConsulted});
  final List<SpecialMessage> intro;
  final List<SpecialMessage> remote;
  final int errorCounter;
  final DateTime? lastConsulted;

  SpecialChatState copyWith(
          {List<SpecialMessage>? intro,
          List<SpecialMessage>? remote,
          int? errorCounter,
          DateTime? lastConsulted}) =>
      SpecialChatState(
          intro: intro ?? this.intro,
          remote: remote ?? this.remote,
          errorCounter: errorCounter ?? this.errorCounter,
          lastConsulted: lastConsulted ?? this.lastConsulted);

  List<SpecialMessage> get messages =>
      (intro + remote)..sort((a, b) => b.sentAt.compareTo(a.sentAt));

  int get unread => lastConsulted == null
      ? messages.length
      : messages
          .where((element) =>
              element.sentAt.isAfter(lastConsulted!) && !element.fromUser)
          .length;

  @override
  List<Object?> get props => [messages, errorCounter, unread, lastConsulted];
}

final class SpecialChatInitial extends SpecialChatState {}
