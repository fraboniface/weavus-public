import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/general/general.dart';
import 'package:app/media/media.dart';

part 'chats_event.dart';
part 'chats_state.dart';

/// [HydratedBloc] holding messages data. It is long-lived and its only
/// function is to keep the local data in sync with the backend.
/// [ChatCubit] is in charge of managing the state of a particular chat
/// while the user uses it.
class ChatsBloc extends HydratedBloc<ChatsEvent, ChatsState> {
  ChatsBloc(
      {required ChatsRepository chatsRepository,
      required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository,
      required MediaRepository mediaRepository})
      : _mediaRepository = mediaRepository,
        _globalSyncRepository = globalSyncRepository,
        _eventsRepository = eventsRepository,
        _chatsRepository = chatsRepository,
        super(const ChatsState()) {
    /// Overwrites the entire map of chats with new data everytime
    /// a global pull is made.
    on<ChatsListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.messagesStream,
          onData: (chats) => state.copyWith(
              chats: chats
                ..removeWhere((key, value) => value.isEmpty)
                ..map((key, value) => MapEntry(key,
                    value..sort(((a, b) => b.savedAt.compareTo(a.savedAt)))))));
    });

    /// Overwrite the list of messages of a given event every time
    /// the event is pulled.
    on<ChatsListenToEventSync>((event, emit) async {
      await emit.forEach(_eventsRepository.messagesStream, onData: (chat) {
        if (chat.value?.isEmpty ?? true) {
          return state.copyWith(
              chats: Map<int, List<ChatMessage>>.of(state.chats)
                ..remove(chat.key));
        } else {
          return state.copyWith(
              chats: Map<int, List<ChatMessage>>.of(state.chats)
                ..[chat.key] = (chat.value!
                  ..sort(((a, b) => b.savedAt.compareTo(a.savedAt)))),
              eventId: chat.key);
        }
      });
    });

    /// Updates the state everytime [ChatsRepository] emits a message
    /// in its stream. Could be incoming messages or messages written
    /// by the currrent user.
    on<ChatsListenToNotifications>((event, emit) async {
      await emit.forEach(_chatsRepository.messagesStream, onData: (record) {
        if (record.message != null) {
          return state.addMessage(record.message!);
        } else {
          final message = state.chats[record.eventId]
              ?.where((m) => m.id == record.messageId)
              .firstOrNull;
          if (message != null) {
            if (record.text != null) {
              // message edited
              return state.editMessageContent(
                  record.messageId, record.eventId, record.text);
            }
            // message deleted
            if (message.mediaId != null) {
              _mediaRepository.addDeletedMediaToStream(message.mediaId!);
            }
            return state.editMessageContent(
                record.messageId, record.eventId, null);
          }
          return state;
        }
      });
    });

    on<ChatsListenToReactions>((event, emit) async {
      await emit.forEach(_chatsRepository.reactionsStream,
          onData: (record) => state.setReaction(
              eventId: record.eventId,
              messageId: record.messageId,
              userId: record.userId,
              emoji: record.emoji));
    });

    on<ChatsSendTextMessage>((event, emit) async {
      final timer = Timer(const Duration(seconds: 1),
          () => emit(state.copyWith(status: MessageStatus.pending)));
      final result = await _chatsRepository.sendMessage(
          eventId: event.eventId,
          text: event.text,
          repliedMessageId: state.repliedMessageId);
      timer.cancel();
      await result.when(
          (ChatMessage message) async => emit(state.copyWith(
              repliedMessageId: const Wrapped.value(null),
              status: MessageStatus.sent)), (error) async {
        addError(error);
        emit(state.copyWith(status: MessageStatus.sendFailed));
      });
    });

    on<ChatsSendMediaMessage>((event, emit) async {
      if (event.publicId == null) {
        emit(state.copyWith(status: MessageStatus.mediaUploadFailed));
        return;
      }
      emit(state.copyWith(status: MessageStatus.pending));
      try {
        var record = await fileToMediaVersions(event.file);
        final result = await _mediaRepository.shareMedia(
            versions: record.versions,
            mediaType: record.mediaType,
            takenAt: record.takenAt,
            eventId: event.eventId,
            eventPublicId: event.publicId!,
            inMessage: true);

        await result.when((Media media) async {
          final result = await _chatsRepository.sendMessage(
              eventId: event.eventId,
              media: media,
              repliedMessageId: state.repliedMessageId);
          await result.when(
              (ChatMessage message) async => emit(state.copyWith(
                  repliedMessageId: const Wrapped.value(null),
                  status: MessageStatus.sent)), (error) async {
            addError(error);
            emit(state.copyWith(status: MessageStatus.sendFailed));
          });
        }, (error) async {
          addError(error);
          emit(state.copyWith(status: MessageStatus.mediaUploadFailed));
        });
      } on InvalidFileTypeException {
        emit(state.copyWith(status: MessageStatus.invalidFileType));
      }
    });

    on<ChatsEditMessage>((event, emit) async {
      final result = await _chatsRepository.editMessage(
          messageId: event.messageId, eventId: event.eventId, text: event.text);
      await result.when(
          (_) async =>
              emit(state.copyWith(editedMessageId: const Wrapped.value(null))),
          (error) async {
        addError(error);
        emit(state.copyWith(status: MessageStatus.sendFailed));
      });
    });

    on<ChatsDeleteMessage>((event, emit) async {
      _chatsRepository.deleteMessageContent(event.messageId, event.eventId);
    });

    on<ChatsSendReaction>((event, emit) async {
      _chatsRepository.addOrDeleteReaction(
          eventId: event.eventId,
          messageId: event.messageId,
          userId: event.userId,
          emoji: event.emoji);
    });

    on<ChatsSetRepliedMessageId>((event, emit) async {
      emit(state.setRepliedMessageId(event.messageId));
    });

    on<ChatsSetEditedMessageId>((event, emit) async {
      emit(state.setEditedMessageId(event.messageId));
    });
  }

  @override
  ChatsState fromJson(Map<String, dynamic> json) =>
      ChatsState(chats: <int, List<ChatMessage>>{
        for (var e in json.entries)
          int.parse(e.key): <ChatMessage>[
            for (var m in e.value) ChatMessage.fromJson(m)
          ]
      });

  @override
  Map<String, dynamic> toJson(ChatsState state) => <String, dynamic>{
        for (var e in state.chats.entries)
          if (e.value.isNotEmpty) e.key.toString(): e.value
      };

  final ChatsRepository _chatsRepository;
  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
  final MediaRepository _mediaRepository;
}
