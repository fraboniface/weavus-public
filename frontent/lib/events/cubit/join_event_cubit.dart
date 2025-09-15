import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:ulid/ulid.dart';

import 'package:app/backend.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/events/events.dart';

part 'join_event_state.dart';

class JoinEventCubit extends Cubit<JoinEventState> {
  JoinEventCubit(
      {required EventsRepository eventsRepository,
      required UsersEventsRepository usersEventsRepository})
      : _usersEventsRepository = usersEventsRepository,
        _eventsRepository = eventsRepository,
        super(JoinEventInitial());

  void noLink() {
    emit(JoinEventNotAnId());
  }

  void fetchFromLink(String link) async {
    emit(JoinEventInitial());
    final result = await _eventsRepository.getEventByPublicId(link);
    await result
        .when((EventModel event) async => emit(JoinEventFetched(event: event)),
            (error) async {
      addError(error);
      emit(JoinEventNotFound());
    });
  }

  String? parseLink(String text) {
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host != deepLinksHost) {
      emit(JoinEventNotAnId());
      return null;
    }
    return uri.path.split('/').last;
  }

  String? decode(String text) {
    String? ulid;
    try {
      final bytes = base64Url.decode(text).toList();
      ulid = Ulid.fromBytes(bytes).toString();
    } catch (e) {
      emit(JoinEventNotAnId());
    }
    return ulid;
  }

  void join(int eventId) async {
    final result =
        await _usersEventsRepository.joinEventViaLink(eventId: eventId);
    await result.when(
        (UserEvent ue) async =>
            emit(JoinEventJoined(event: state.event, userEvent: ue)),
        (error) async {
      addError(error);
      emit(JoinEventJoinFailed(event: state.event));
    });
  }

  final EventsRepository _eventsRepository;
  final UsersEventsRepository _usersEventsRepository;
}
