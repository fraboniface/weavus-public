import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:ulid/ulid.dart';

import 'package:app/backend.dart';
import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/media/media.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users_events/users_events.dart';

class EventsRepository {
  Stream<MapEntry<int, List<ChatMessage>?>> get messagesStream =>
      _messagesController.stream;
  Stream<MapEntry<int, Map<int, Media>?>> get mediaStream =>
      _mediaController.stream;
  Stream<MapEntry<int, Map<int, UserEvent>?>> get eventUsersStream =>
      _eventUsersController.stream;
  Stream<MapEntry<int, Map<int, Expense>?>> get expensesStream =>
      _expensesController.stream;
  Stream<MapEntry<int, Map<int, Poll>?>> get pollsStream =>
      _pollsController.stream;
  Stream<
      ({
        int eventId,
        Event? event,
        int? coverMediaId,
        String? currency,
        bool preventDeleteMessage
      })> get eventsStream => _eventsController.stream;

  Future<Result<Event, Exception>> getEvent(int eventId) async {
    final request = http.Request("GET", uri.resolve('event/$eventId'));
    final successLog = "Event $eventId synchronized";
    final errorLog = "Event $eventId could not be synchronized";
    return _requestAndProcessResult(request, successLog, errorLog,
        timeout: const Duration(seconds: 15));
  }

  Future<Result<EventModel, Exception>> getEventByPublicId(
      String publicId) async {
    final request = http.Request("GET", uri.resolve('events/$publicId'));
    final successLog = "Event $publicId fetched";
    final errorLog = "Event $publicId could not be fetched";
    return _requestAndProcessResult(request, successLog, errorLog,
        warnDependents: false);
  }

  Future<Result<Event, Exception>> createEvent({
    required String title,
    required bool isGroup,
    required bool centralized,
    required bool allDay,
    required bool guestsCanInvite,
    String? description,
    String? location,
    DateTime? start,
    DateTime? end,
    List<int> usersIds = const [],
    List<int> organizersIds = const [],
  }) async {
    final publicId = Ulid();
    final event = {
      'public_id': publicId.toString(),
      'public_id_uuid': publicId.toUuid(),
      'is_group': isGroup,
      'centralized': centralized,
      'all_day': allDay,
      'guests_can_invite': guestsCanInvite,
      'title': title,
      'description': description,
      'location': location,
      'start': start?.toString(),
      'end': end?.toString(),
      'users_ids': usersIds,
      'organizers_ids': organizersIds
    };
    var request = http.Request("POST", uri.resolve('event'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(event);

    final successLog = "Event $title created with public id $publicId";
    final errorLog = "Event $title could not be created";
    return _requestAndProcessResult(request, successLog, errorLog,
        successCode: 201);
  }

  /// Sends a PUT request to the backend to modify the event in database.
  /// isGroup is not passed as it will be left unchanged.
  Future<Result<Event, Exception>> editEvent({
    required int eventId,
    required String title,
    required bool allDay,
    String? description,
    String? location,
    DateTime? start,
    DateTime? end,
    int? coverMediaId,
    List<int> usersIds = const [],
    List<int>? organizersIds,
  }) async {
    final event = {
      'id': eventId,
      'title': title,
      'description': description,
      'location': location,
      'all_day': allDay,
      'start': start?.toString(),
      'end': end?.toString(),
      'cover_media_id': coverMediaId,
      'users_ids': usersIds,
      if (organizersIds != null) 'organizers_ids': organizersIds
    };
    var request = http.Request("PUT", uri.resolve('event'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(event);
    final successLog = "Event $title updated";
    final errorLog = "Event $title could not be updated";
    return _requestAndProcessResult(request, successLog, errorLog);
  }

  Future<Result<bool, Exception>> patchEventSettings({
    required int eventId,
    bool? centralized,
    bool? guestsCanInvite,
    bool? guestsCanSeeGuests,
    bool? guestsCanSendMessages,
  }) async {
    final patch = {
      'event_id': eventId,
      if (centralized != null) 'centralized': centralized,
      if (guestsCanInvite != null) 'guests_can_invite': guestsCanInvite,
      if (guestsCanSeeGuests != null)
        'guests_can_see_guests': guestsCanSeeGuests,
      if (guestsCanSendMessages != null)
        'guests_can_send_messages': guestsCanSendMessages,
    };
    final request = http.Request('PATCH', uri.resolve('event/settings'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(patch);
    final result = await requestWrapper(request);
    return result.when(
        (_) async => const Success(true), (error) => Error(error));
  }

  Future<bool> setCoverImage(int eventId, int? mediaId) async {
    final data = {'event_id': eventId};
    if (mediaId != null) {
      data['media_id'] = mediaId;
    }
    final request = http.Request("PATCH", uri.resolve('event/cover'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request, successCode: 204);
    if (result.isSuccess()) {
      _eventsController.sink.add((
        eventId: eventId,
        event: null,
        coverMediaId: mediaId,
        currency: null,
        preventDeleteMessage: false
      ));
      return true;
    }
    return false;
  }

  Future<bool> deleteEvent(int eventId) async {
    final request = http.Request("DELETE", uri.resolve('event/$eventId'));
    final result = await requestWrapper(request, successCode: 204);
    removeEvent(eventId);
    return result.isSuccess();
  }

  Future<bool> setCurrency(int eventId, String currencyCode) async {
    final request = http.Request(
        "PATCH",
        uri.resolve('event/currency').replace(queryParameters: {
          'event_id': eventId.toString(),
          'currency': currencyCode
        }));
    final result = await requestWrapper(request, successCode: 204);
    if (result.isSuccess()) {
      _eventsController.sink.add((
        eventId: eventId,
        event: null,
        coverMediaId: null,
        currency: currencyCode,
        preventDeleteMessage: false
      ));
      return true;
    }
    return false;
  }

  void removeEvent(int eventId,
      {bool warnUsersEvents = true, bool preventDeleteMessage = false}) async {
    _eventsController.sink.add((
      eventId: eventId,
      event: null,
      coverMediaId: null,
      currency: null,
      preventDeleteMessage: preventDeleteMessage
    ));
    _messagesController.sink.add(MapEntry(eventId, null));
    _mediaController.sink.add(MapEntry(eventId, null));
    _expensesController.sink.add(MapEntry(eventId, null));
    _pollsController.sink.add(MapEntry(eventId, null));
    if (warnUsersEvents) {
      _eventUsersController.sink.add(MapEntry(eventId, null));
    }
  }

  Future<Result<EventModel, Exception>> _requestAndProcessResult(
      http.Request request, String successLog, String errorLog,
      {int successCode = 200,
      bool warnDependents = true,
      Duration? timeout}) async {
    final result = await requestWrapper(request,
        successCode: successCode, timeout: timeout);
    return result.when((response) {
      final eventData = safeDecode(response.bodyBytes);
      final event = EventModel.fromJson(eventData);
      if (warnDependents) {
        _warnDependents(event);
      }
      log(successLog);
      return Success(event);
    }, (error) {
      log(errorLog);
      return Error(error);
    });
  }

  void _warnDependents(EventModel event) {
    _eventsController.sink.add((
      eventId: event.id,
      event: event,
      coverMediaId: null,
      currency: null,
      preventDeleteMessage: false
    ));
    _messagesController.sink
        .add(MapEntry<int, List<ChatMessage>>(event.id, event.messages));
    _mediaController.sink
        .add(MapEntry<int, Map<int, Media>>(event.id, event.media));
    _pollsController.sink
        .add(MapEntry<int, Map<int, Poll>>(event.id, event.polls));
    _eventUsersController.sink
        .add(MapEntry<int, Map<int, UserEvent>>(event.id, event.eventUsers));
    _expensesController.sink
        .add(MapEntry<int, Map<int, Expense>>(event.id, event.expenses));
  }

  void dispose() {
    _eventsController.close();
    _eventUsersController.close();
    _expensesController.close();
    _mediaController.close();
    _messagesController.close();
    _pollsController.close();
  }

  final _messagesController =
      StreamController<MapEntry<int, List<ChatMessage>?>>();
  final _mediaController = StreamController<MapEntry<int, Map<int, Media>?>>();
  final _expensesController =
      StreamController<MapEntry<int, Map<int, Expense>?>>();
  final _pollsController = StreamController<MapEntry<int, Map<int, Poll>?>>();
  final _eventUsersController =
      StreamController<MapEntry<int, Map<int, UserEvent>?>>();
  final _eventsController = StreamController<
      ({
        int eventId,
        Event? event,
        int? coverMediaId,
        String? currency,
        bool preventDeleteMessage
      })>.broadcast();
}
