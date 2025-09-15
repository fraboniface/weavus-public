import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:app/backend.dart';
import 'package:app/chats/chats.dart';
import 'package:app/media/media.dart';

/// Repository holding all backend operations related to messages.
///
/// It emits a stream of messages that is listened to by
/// - [ChatsBloc] to save or delete messages;
/// - [ChatsCubit to display in the chat new incoming messages (or delete);
/// - [UsersEventsBloc] to count unread messages.
class ChatsRepository {
  ChatsRepository({required MediaRepository mediaRepository})
      : _mediaRepository = mediaRepository;

  Stream<({int eventId, int messageId, ChatMessage? message, String? text})>
      get messagesStream => _messageController.stream;
  Stream<({int eventId, int userId, int messageId, String? emoji})>
      get reactionsStream => _reactionController.stream;

  void addMessageToStream(ChatMessage message) => _messageController.sink.add((
        messageId: message.id,
        eventId: message.eventId,
        message: message,
        text: null // used only when the message has been modified
      ));

  void addMediaToStream(Media media) => _mediaRepository.addToStream(media);

  void propagateMessageReaction(
      {required int eventId,
      required int messageId,
      required int userId,
      required String? emoji}) {
    _reactionController.sink.add(
        (eventId: eventId, messageId: messageId, userId: userId, emoji: emoji));
  }

  /// Requests the backend to save a message and inform other users.
  /// If successful, emits the message in the stream
  /// along with its optional Media object.
  Future<Result<ChatMessage, Exception>> sendMessage(
      {required int eventId,
      String? text,
      Media? media,
      int? repliedMessageId}) async {
    final message = {
      'event_id': eventId,
      'sent_at': DateTime.now().toUtc().toString(),
      if (text != null) 'text': text,
      if (media != null) 'media_id': media.id,
      if (repliedMessageId != null) 'replied_message_id': repliedMessageId,
    };
    var request = http.Request("POST", uri.resolve('message'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(message);

    final result = await requestWrapper(request, successCode: 201);
    return result.when((response) {
      final messageData = safeDecode(response.bodyBytes);
      final message = ChatMessage.fromJson(messageData);
      addMessageToStream(
          ChatMessageWithMedia.from(message: message, media: media));
      return Success(message);
    }, (error) => Error(error));
  }

  /// Requests the backend to save a message and inform other users.
  /// If successful, emits the message in the stream
  /// along with its optional Media object.
  Future<Result<bool, Exception>> editMessage({
    required int eventId,
    required int messageId,
    required String text,
  }) async {
    final message = {'message_id': messageId, 'text': text};
    var request = http.Request("PATCH", uri.resolve('message'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(message);

    final result = await requestWrapper(request, successCode: 204);
    return result.when((response) {
      propagateMessageEdit(messageId, eventId, text);
      return const Success(true);
    }, (error) => Error(error));
  }

  /// Requests the backend to delete the content of message [messageId].
  /// It will still appearf
  Future<Result<bool, Exception>> deleteMessageContent(
      int messageId, int eventId) async {
    var request = http.Request("DELETE", uri.resolve('message/$messageId'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((success) {
      propagateMessageEdit(messageId, eventId);
      return const Success(true);
    }, (error) => Error(error));
  }

  /// Receives an incoming message, fetches its potential Media object,
  /// and add it to the stream.
  void receiveChatMessage(Map<String, dynamic> messageData) async {
    final message = ChatMessage.fromJson(messageData);
    if (message.mediaId != null) {
      final result = await _mediaRepository.getMedia(message.mediaId!);
      result.whenSuccess((Media media) {
        addMessageToStream(
            ChatMessageWithMedia.from(message: message, media: media));
        addMediaToStream(media);
      });
    } else {
      addMessageToStream(message);
    }
  }

  /// Warns listeners of [messagesStream] that the content of
  /// message [messageId] in event [eventId] has been deleted.
  void propagateMessageEdit(int messageId, int eventId, [String? text]) {
    _messageController.sink.add(
        (messageId: messageId, eventId: eventId, message: null, text: text));
  }

  /// Sends emoji reaction [emoji] for user [userId] on message [messageId] of event [eventId].
  /// If [emoji] is null, deletes the reaction of the user on that message.
  void addOrDeleteReaction(
      {required int eventId,
      required int messageId,
      required int userId,
      String? emoji}) async {
    final endpoint = emoji != null ? 'add-reaction' : 'delete-reaction';
    final successCode = emoji != null ? 201 : 204;
    final message = {
      'message_id': messageId,
      'emoji': emoji,
    };
    var request = http.Request("POST", uri.resolve('message/$endpoint'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(message);
    final result = await requestWrapper(request, successCode: successCode);
    if (result.isSuccess()) {
      propagateMessageReaction(
          eventId: eventId, messageId: messageId, userId: userId, emoji: emoji);
    }
  }

  void dispose() {
    _messageController.close();
  }

  final MediaRepository _mediaRepository;
  final _messageController = StreamController<
      ({
        int eventId,
        int messageId,
        ChatMessage? message,
        String? text
      })>.broadcast();
  final _reactionController = StreamController<
      ({int eventId, int userId, int messageId, String? emoji})>.broadcast();
}
