import 'dart:async';
import 'dart:developer';
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/expenses/data/expense_model.dart';
import 'package:app/extensions.dart';
import 'package:app/media/media.dart';
import 'package:app/polls/polls.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

/// Repository whose main function is to make a global pull of the user's data
/// and tell all long-lived BLoCs to update their own data through streams.
///
/// The [clearAll] method is used to delete data throughout all BLoCs
/// when the user logs out.
///
/// Data emitted by this repository is considered as the new source of truth
/// in the entire app and will overwrite all previous data.
class GlobalSyncRepository {
  Stream<Map<int, Event>> get eventsStream => _eventsController.stream;

  Stream<Map<int, Map<int, Expense>>> get expensesStream =>
      _expensesController.stream;

  Stream<Map<int, Map<int, Media>>> get mediaStream => _mediaController.stream;

  Stream<Map<int, List<ChatMessage>>> get messagesStream =>
      _messagesController.stream;

  Stream<Map<int, Map<int, Poll>>> get pollsStream => _pollsController.stream;

  Stream<({List<SpecialMessage> messages, DateTime? lastSeen})?>
      get specialMessagesStream => _specialMessagesController.stream;

  Stream<({User? user, Set<User> usersFromEvents})?> get userStream =>
      _usersController.stream;

  Stream<Map<int, Map<int, UserEvent>>?> get usersEventsStream =>
      _usersEventsController.stream;

  Future<Result<bool, Exception>> syncAll() async {
    final request = http.Request("GET", uri.resolve('user'));
    final result =
        await requestWrapper(request, timeout: const Duration(seconds: 15));
    return result.when((response) {
      final data = safeDecode(response.bodyBytes);
      _updateAll(data);
      log("All data synchronized");
      return Success(data['fcm_token_expired'] ?? true);
    }, (error) {
      log("General synchronization failed: $error");
      return Error(error);
    });
  }

  void clearAll() {
    _eventsController.sink.add({});
    _expensesController.sink.add({});
    _mediaController.sink.add({});
    _messagesController.sink.add({});
    _pollsController.sink.add({});
    _specialMessagesController.sink.add(null);
    _usersController.sink.add(null);
    _usersEventsController.sink.add(null);
  }

  void _updateAll(Map<String, dynamic> data) {
    final user = User.fromJson(data);
    if (!data.containsKey('events')) {
      _usersController.sink.add((user: user, usersFromEvents: const {}));
      return;
    }

    if (data.containsKey('special_messages')) {
      final specialMessages = <SpecialMessage>[
        for (var m in data['special_messages']) SpecialMessage.fromJson(m)
      ];
      _specialMessagesController.sink.add((
        messages: specialMessages,
        lastSeen: DateTimeExtension.tryParseUtc(data['last_seen_special_chat'])
      ));
    }

    final rawEvents = <int, EventModel>{
      for (var event in data['events']) event['id']: EventModel.fromJson(event)
    };
    _usersController.sink.add((
      user: user,
      usersFromEvents: rawEvents.values.expand((event) => event.users).toSet()
    ));

    final events = Map<int, Event>.from(rawEvents);
    _eventsController.sink.add(events);

    final usersEvents = <int, Map<int, UserEvent>>{
      for (var event in rawEvents.values) event.id: event.eventUsers
    };
    _usersEventsController.sink.add(usersEvents);

    final eventsMessages = <int, List<ChatMessage>>{
      for (var event in rawEvents.values) event.id: event.messages
    };
    _messagesController.sink.add(eventsMessages);

    final eventsMedia = <int, Map<int, Media>>{
      for (var event in rawEvents.values) event.id: event.media
    };
    _mediaController.sink.add(eventsMedia);

    final eventsExpenses = <int, Map<int, Expense>>{
      for (var event in rawEvents.values) event.id: event.expenses
    };
    _expensesController.sink.add(eventsExpenses);

    final eventsPolls = <int, Map<int, Poll>>{
      for (var event in rawEvents.values) event.id: event.polls
    };
    _pollsController.sink.add(eventsPolls);
  }

  void dispose() {
    _eventsController.close();
    _expensesController.close();
    _mediaController.close();
    _messagesController.close();
    _pollsController.close();
    _usersController.close();
    _usersEventsController.close();
  }

  final _eventsController = StreamController<Map<int, Event>>.broadcast();
  final _expensesController = StreamController<Map<int, Map<int, Expense>>>();
  final _mediaController = StreamController<Map<int, Map<int, Media>>>();
  final _messagesController = StreamController<Map<int, List<ChatMessage>>>();
  final _pollsController = StreamController<Map<int, Map<int, Poll>>>();
  final _specialMessagesController = StreamController<
      ({List<SpecialMessage> messages, DateTime? lastSeen})?>();
  final _usersController =
      StreamController<({User? user, Set<User> usersFromEvents})?>.broadcast();
  final _usersEventsController =
      StreamController<Map<int, Map<int, UserEvent>>?>();
}
