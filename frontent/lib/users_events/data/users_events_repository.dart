import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:app/backend.dart';

import 'user_event_model.dart';

/// Repository holding API calls related to UserEvent objects.
class UsersEventsRepository {
  /// Sends a reply [coming] to event [eventId].
  /// [coming] = true => participation confirmed
  /// [coming] = false => invitation declined
  /// [coming] = null => maybe coming, reset to initial state
  /// If [userId] is null, the reply is in the name of the current user.
  /// If [userId] is not null, the reply is made in the name of the user with this id.
  /// This works only if the current user is an admin and user [userId] a guest of event [eventId].
  Future<Result<UserEvent, Exception>> replyToEvent(
      {required int eventId, required bool? coming, int? userId}) async {
    var data = <String, dynamic>{'event_id': eventId};
    if (coming != null) {
      data['bool_value'] = coming;
    }
    late final String successLog;
    late final String errorLog;
    if (userId != null) {
      data['user_id'] = userId;
      successLog = "Reply to event $eventId for user $userId saved: $coming";
      errorLog = "Failed to reply to event $eventId for user $userId";
    } else {
      successLog = "Reply to event $eventId saved: $coming";
      errorLog = "Failed to reply to event $eventId";
    }
    var request = http.Request("PATCH", uri.resolve('reply-to-event'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  /// Auto-invites the current user to the event with id [eventId].
  Future<Result<UserEvent, Exception>> joinEventViaLink(
      {required int eventId}) async {
    var request = http.Request("POST", uri.resolve('join-event'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'event_id': eventId});
    final successLog = "Event $eventId join via link";
    final errorLog = "Failed to join event $eventId";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  /// Deletes the UserEvent object connecting the current user and event [eventId].
  Future<Result<bool, Exception>> quitEvent(int eventId) async {
    var request = http.Request("PUT", uri.resolve('quit-event'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'event_id': eventId});
    final result = await requestWrapper(request, successCode: 204);
    return result.when(
        (success) => const Success(true), (error) => Error(error));
  }

  /// Sets [newInvitation] and [updated] to false in the UserEvent object
  /// connecting the current user and event [eventId].
  Future<Result<UserEvent, Exception>> markEventRead(int eventId) async {
    var request = http.Request("PATCH", uri.resolve('mark-event-read'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'event_id': eventId});
    final successLog = "Event $eventId marked as read";
    final errorLog = "Failed to mark event $eventId as read";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  /// Sets [newMessages] to 0 in the UserEvent object
  /// connecting the current user and event [eventId].
  Future<Result<UserEvent, Exception>> markChatRead(int eventId) async {
    var request = http.Request("PATCH", uri.resolve('mark-chat-read'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'event_id': eventId});
    final successLog = "Chat of event $eventId marked as read";
    final errorLog = "Failed to mark chat of event $eventId as read";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  /// Sets [newMedia] to 0 in the UserEvent object
  /// connecting the current user and event [eventId].
  Future<Result<UserEvent, Exception>> markGallerySeen(int eventId) async {
    var request = http.Request("PATCH", uri.resolve('mark-gallery-seen'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode({'event_id': eventId});
    final successLog = "Gallery of event $eventId marked as seen";
    final errorLog = "Failed to mark gallery chat of event $eventId as seen";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  /// Toggles notifications for this event and for the current user.
  Future<Result<bool, Exception>> toggleNotifications(int eventId) async {
    var request = http.Request(
        "PATCH", uri.resolve('event/$eventId/toggle-notifications'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((response) {
      return const Success(true);
    }, (error) {
      return Error(error);
    });
  }

  /// Toggles hidden status for this event and for the current user.
  /// A hidden event will not appear in the main app screens, but can be accessed
  /// from the user's profile.
  Future<Result<bool, Exception>> toggleHidden(int eventId) async {
    var request =
        http.Request("PATCH", uri.resolve('event/$eventId/toggle-hidden'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((response) {
      return const Success(true);
    }, (error) {
      return Error(error);
    });
  }

  /// Sets [isOrganizer] to [admin] in the UserEvent object
  /// connecting user [userId] and event [eventId].
  /// The current user must be admin of the event.
  Future<Result<UserEvent, Exception>> setAdmin(
      int eventId, int userId, bool admin) async {
    final data = {'event_id': eventId, 'user_id': userId, 'bool_value': admin};
    var request = http.Request("PATCH", uri.resolve('set-admin'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final successLog =
        "Admin rights of user $userId on event $eventId have been changed to $admin";
    final errorLog =
        "Failed to change admin rights of user $userId on event $eventId";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  Future<Result<UserEvent, Exception>> _requestAndProcessResult(
      http.Request request, String successLog, String errorLog) async {
    final result = await requestWrapper(request);
    return result.when((response) {
      final replyData = safeDecode(response.bodyBytes);
      log(successLog);
      return Success(UserEvent.fromJson(replyData));
    }, (error) {
      log('$errorLog: $error');
      return Error(error);
    });
  }
}
