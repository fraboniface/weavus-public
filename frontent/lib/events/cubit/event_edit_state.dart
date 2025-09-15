part of 'event_edit_cubit.dart';

enum EventEditStatus {
  initial,
  loading,
  eventCreated,
  eventCreatedWithoutCover,
  groupCreated,
  groupCreatedWithoutCover,
  creationFailed,
  updated,
  updatedWithoutCover,
  updateFailed,
}

class EventEditState extends Equatable {
  const EventEditState(
      {this.isGroup = false,
      this.allDay = false,
      this.centralized = false,
      this.guestsCanInvite = false,
      this.title = '',
      this.id,
      this.location,
      this.start,
      this.end,
      this.coverImage,
      this.coverMediaId,
      this.description,
      this.invitedIds = const {},
      this.organizersIds = const {},
      this.status = EventEditStatus.initial});

  final bool isGroup;
  final bool allDay;
  final bool centralized;
  final bool guestsCanInvite;
  final String title;
  final int? id;
  final String? location;
  final DateTime? start;
  final DateTime? end;
  final XFile? coverImage;
  final int? coverMediaId;
  final String? description;
  final Set<int> invitedIds;
  final Set<int> organizersIds;
  final EventEditStatus status;

  EventEditState copyWith(
          {int? id,
          bool? allDay,
          bool? centralized,
          bool? guestsCanInvite,
          String? title,
          Wrapped<String?>? location,
          Wrapped<DateTime?>? start,
          Wrapped<DateTime?>? end,
          Wrapped<String?>? description,
          Wrapped<XFile?>? coverImage,
          Wrapped<int?>? coverMediaId,
          Set<int>? invitedIds,
          Set<int>? organizersIds,
          EventEditStatus? status}) =>
      EventEditState(
        isGroup: isGroup,
        id: id ?? this.id,
        title: title ?? this.title,
        allDay: allDay ?? this.allDay,
        centralized: centralized ?? this.centralized,
        guestsCanInvite: guestsCanInvite ?? this.guestsCanInvite,
        invitedIds: invitedIds ?? this.invitedIds,
        organizersIds: organizersIds ?? this.organizersIds,
        status: status ?? this.status,
        location: location != null ? location.value : this.location,
        description: description != null ? description.value : this.description,
        coverImage: coverImage != null ? coverImage.value : this.coverImage,
        coverMediaId:
            coverMediaId != null ? coverMediaId.value : this.coverMediaId,
        start: start != null ? start.value : this.start,
        end: end != null ? end.value : this.end,
      );

  EventEditState loading() => copyWith(status: EventEditStatus.loading);

  bool get datesInvalid =>
      start != null && end != null && end!.isBefore(start!);

  bool get hasCover => coverImage != null || coverMediaId != null;

  @override
  List<Object?> get props => [
        isGroup,
        centralized,
        guestsCanInvite,
        id,
        title,
        location,
        allDay,
        start,
        end,
        coverImage,
        coverMediaId,
        description,
        invitedIds,
        organizersIds,
        status
      ];
}

final class EventEditInitial extends EventEditState {
  EventEditInitial(
      {required int currentUserId,
      required bool isGroup,
      Map<int, UserEvent> eventUsers = const {},
      Event? event})
      : super(
          isGroup: event?.isGroup ?? isGroup,
          centralized: event?.centralized ?? false,
          allDay: event?.allDay ?? false,
          guestsCanInvite: event?.guestsCanInvite ?? false,
          id: event?.id,
          title: event?.title ?? '',
          location: event?.location,
          description: event?.description,
          start: event?.start,
          end: event?.end,
          coverMediaId: event?.coverMediaId,
          invitedIds: <int>{
            for (var ue in eventUsers.values)
              if (!ue.isOrganizer) ue.userId
          },
          organizersIds: <int>{
            for (var ue in eventUsers.values)
              if (ue.isOrganizer) ue.userId
          },
        );
}
