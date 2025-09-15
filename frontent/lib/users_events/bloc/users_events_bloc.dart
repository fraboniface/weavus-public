import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:app/events/events.dart';
import 'package:app/general/global_sync_repository.dart';
import 'package:app/users_events/users_events.dart';

part 'users_events_event.dart';
part 'users_events_state.dart';

/// Long-lived [HydratedBloc] managing [UserEvent] objects.
/// Its data is automatically persisted to local storage.
class UsersEventsBloc extends HydratedBloc<UsersEventsEvent, UsersEventsState> {
  UsersEventsBloc(
      {required UsersEventsRepository usersEventsRepository,
      required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _globalSyncRepository = globalSyncRepository,
        _eventsRepository = eventsRepository,
        _usersEventsRepository = usersEventsRepository,
        super(UsersEventsInitial()) {
    on<UsersEventsListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.usersEventsStream,
          onData: (usersEvents) {
        if (usersEvents == null) {
          // null is a delete signal sent on logout
          return UsersEventsInitial();
        } else {
          return state.copyWith(usersEvents: usersEvents);
        }
      });
    });

    on<UsersEventsListenToUserSet>((event, emit) async {
      await emit.forEach(_globalSyncRepository.userStream,
          onData: (record) => state.setUserId(record?.user?.id));
    });

    on<UsersEventsListenToEventSync>((event, emit) async {
      await emit.forEach(_eventsRepository.eventUsersStream, onData: (entry) {
        final int eventId = entry.key;
        final Map<int, UserEvent>? eventUsers = entry.value;
        if (eventUsers == null) {
          return state.copyWith(
              usersEvents: Map<int, Map<int, UserEvent>>.of(state.usersEvents)
                ..remove(eventId));
        } else {
          return state.copyWith(
              usersEvents: Map<int, Map<int, UserEvent>>.of(state.usersEvents)
                ..update(eventId, (value) => eventUsers,
                    ifAbsent: () => eventUsers));
        }
      });
    });

    on<SetReply>((event, emit) async {
      if (event.otherUserId != null) {
        final ue = state.get(event.eventId);
        if (ue?.isOrganizer != true) {
          return;
        }
      }
      final result = await _usersEventsRepository.replyToEvent(
          eventId: event.eventId,
          userId: event.otherUserId,
          coming: event.coming);
      await result.when(
          (UserEvent ue) async =>
              emit(state.copyWithElement(ue, status: UserEventStatus.replied)),
          (error) async {
        addError(error);
        emit(state.copyWithStatus(UserEventStatus.replyFailed));
      });
    });

    on<UserEventAdded>((event, emit) async {
      emit(state.copyWithElement(event.ue));
    });

    on<QuitEventRequested>((event, emit) async {
      final result = await _usersEventsRepository.quitEvent(event.eventId);
      await result.when((success) async {
        emit(state.copyWith(
            usersEvents: Map.of(state.usersEvents)
              ..removeWhere((key, value) => key == event.eventId),
            status: event.isGroup
                ? UserEventStatus.groupQuit
                : UserEventStatus.eventQuit));
        _eventsRepository.removeEvent(event.eventId,
            warnUsersEvents: false, preventDeleteMessage: true);
      }, (error) async {
        addError(error);
        emit(state.copyWithStatus(UserEventStatus.failedToQuit));
      });
    });

    on<EventRead>((event, emit) async {
      final ue = state.get(event.eventId);
      if (ue != null) {
        emit(state.copyWithElement(
            ue.copyWith(lastSeenInfo: DateTime.now().toUtc())));
        if (event.tellBackend) {
          final result =
              await _usersEventsRepository.markEventRead(event.eventId);
          await result.whenError((error) async => addError(error));
        }
      }
    });

    on<ChatRead>((event, emit) async {
      final ue = state.get(event.eventId);
      if (ue != null) {
        emit(state.copyWithElement(
            ue.copyWith(lastSeenChat: DateTime.now().toUtc())));
        if (event.tellBackend) {
          final result =
              await _usersEventsRepository.markChatRead(event.eventId);
          await result.whenError((error) async => addError(error));
        }
      }
    });

    on<GallerySeen>((event, emit) async {
      final ue = state.get(event.eventId)!;
      emit(state.copyWithElement(
          ue.copyWith(lastSeenGallery: DateTime.now().toUtc())));
      if (event.tellBackend) {
        final result =
            await _usersEventsRepository.markGallerySeen(event.eventId);
        await result.whenError((error) async => addError(error));
      }
    });

    on<SetAdmin>((event, emit) async {
      final result = await _usersEventsRepository.setAdmin(
          event.eventId, event.userId, event.admin);
      await result.when(
          (UserEvent ue) async => emit(
              state.copyWithElement(ue, status: UserEventStatus.adminChanged)),
          (error) async {
        addError(error);
        emit(state.copyWithStatus(UserEventStatus.adminChangeFailed));
      });
    });

    on<ToggleNotifications>((event, emit) async {
      final result =
          await _usersEventsRepository.toggleNotifications(event.eventId);
      await result.when((_) async {
        final ue = state.get(event.eventId);
        if (ue != null) {
          emit(state
              .copyWithElement(ue.copyWith(notifications: !ue.notifications)));
        }
      }, (error) async {
        addError(error);
        emit(state.copyWithStatus(UserEventStatus.error));
      });
    });

    on<ToggleHidden>((event, emit) async {
      final result = await _usersEventsRepository.toggleHidden(event.eventId);
      await result.when((_) async {
        final ue = state.get(event.eventId);
        if (ue != null) {
          emit(state.copyWithElement(ue.copyWith(hideEvent: !ue.hideEvent)));
        }
      }, (error) async {
        addError(error);
        emit(state.copyWithStatus(UserEventStatus.error));
      });
    });
  }

  @override
  UsersEventsState fromJson(Map<String, dynamic> json) => UsersEventsState(
      userId: int.tryParse(json['userId']),
      usersEvents: Map.of(json['usersEvents']).map((key, value) => MapEntry(
              int.parse(key), <int, UserEvent>{
            for (var e in value.entries)
              int.parse(e.key): UserEvent.fromJson(e.value)
          })));

  @override
  Map<String, dynamic> toJson(UsersEventsState state) => {
        'userId': state.userId.toString(),
        'usersEvents': state.usersEvents.map((key, value) => MapEntry(
            key.toString(),
            value
                .map((key, value) => MapEntry(key.toString(), value.toJson()))))
      };

  final UsersEventsRepository _usersEventsRepository;
  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
}
