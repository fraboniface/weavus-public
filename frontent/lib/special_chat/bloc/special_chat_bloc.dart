import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:app/extensions.dart';
import 'package:app/general/global_sync_repository.dart';
import 'package:app/special_chat/special_chat.dart';

part 'special_chat_event.dart';
part 'special_chat_state.dart';

class SpecialChatBloc extends HydratedBloc<SpecialChatEvent, SpecialChatState> {
  SpecialChatBloc(
      {required SpecialChatRepository specialChatRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _specialChatRepository = specialChatRepository,
        _globalSyncRepository = globalSyncRepository,
        super(SpecialChatInitial()) {
    on<SpecialChatListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.specialMessagesStream,
          onData: (record) {
        if (record == null) {
          // null is a delete signal sent on logout
          return SpecialChatInitial();
        } else {
          return state.copyWith(
              remote: record.messages, lastConsulted: record.lastSeen);
        }
      });
    });
    on<SpecialChatListenToNotifications>((event, emit) async {
      await emit.forEach(_specialChatRepository.stream,
          onData: (message) =>
              state.copyWith(remote: List.of(state.remote)..add(message)));
    });

    on<SpecialChatSetLastConsulted>((event, emit) {
      emit(state.copyWith(lastConsulted: DateTime.now().toUtc()));
      if (event.warnBackend) {
        _specialChatRepository.markAsRead();
      }
    });

    on<SpecialChatSetIntroMessages>((event, emit) {
      emit(state.copyWith(intro: event.messages));
    });

    on<SpecialChatSendFeedback>((event, emit) async {
      final sentAt = DateTime.now().toUtc();
      final result = await _specialChatRepository.post(event.text, sentAt);
      await result.when((success) async {
        final msg = SpecialMessage(
            text: event.text,
            sentAt: sentAt,
            fromUser: true,
            category: SpecialMessageType.feedback);
        emit(state.copyWith(remote: List.of(state.remote)..add(msg)));
      }, (error) async {
        addError(error);
        emit(state.copyWith(errorCounter: state.errorCounter + 1));
      });
    });
  }

  @override
  SpecialChatState fromJson(Map<String, dynamic> json) =>
      SpecialChatState(intro: <SpecialMessage>[
        for (var m in json['intro']) SpecialMessage.fromJson(m)
      ], remote: <SpecialMessage>[
        for (var m in json['remote']) SpecialMessage.fromJson(m)
      ], lastConsulted: DateTimeExtension.tryParseUtc(json['last_consulted']));

  @override
  Map<String, dynamic> toJson(SpecialChatState state) => {
        'intro': state.intro,
        'remote': state.remote,
        'last_consulted': state.lastConsulted.toString()
      };

  final SpecialChatRepository _specialChatRepository;
  final GlobalSyncRepository _globalSyncRepository;
}
