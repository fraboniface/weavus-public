import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:app/extensions.dart';

part 'user_event_model.g.dart';

enum ParticipationStatus {
  @JsonValue('initial')
  initial,

  @JsonValue('yes')
  yes,

  @JsonValue('no')
  no,

  @JsonValue('maybe')
  maybe,
}

/// For temporary backward compatibility
bool? participationToBool(ParticipationStatus p) {
  switch (p) {
    case ParticipationStatus.yes:
      return true;
    case ParticipationStatus.no:
      return false;
    default:
      return null;
  }
}

/// For ranking purposes
int participationToInt(ParticipationStatus p) {
  switch (p) {
    case ParticipationStatus.yes:
      return 3;
    case ParticipationStatus.maybe:
      return 2;
    case ParticipationStatus.initial:
      return 1;
    case ParticipationStatus.no:
      return 0;
  }
}

int participationCompareTo(ParticipationStatus a, ParticipationStatus b) =>
    participationToInt(a).compareTo(participationToInt(b));

/// Association object between a user [userId] and an event [eventId].
///
/// Only exists if the user is an admin or has been invited to that event.
/// Contains additional information about participation and unseen updates.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class UserEvent extends Equatable {
  const UserEvent(
      {required this.userId,
      required this.eventId,
      this.isOrganizer = false,
      this.participation = ParticipationStatus.initial,
      this.probability,
      this.replyDate,
      this.lastSeenInfo,
      this.lastSeenChat,
      this.lastSeenGallery,
      this.notifications = true,
      this.hideEvent = false});

  factory UserEvent.fromJson(Map<String, dynamic> json) =>
      _$UserEventFromJson(json);
  Map<String, dynamic> toJson() => _$UserEventToJson(this);

  /// We don't need Wrapped for nullable values because they are only
  /// null at first and can't be set to null later on.
  UserEvent copyWith(
          {bool? isOrganizer,
          ParticipationStatus? participation,
          int? probability,
          DateTime? lastSeenInfo,
          DateTime? lastSeenChat,
          DateTime? lastSeenGallery,
          bool? notifications,
          bool? hideEvent}) =>
      UserEvent(
          userId: userId,
          eventId: eventId,
          participation: participation ?? this.participation,
          probability: probability ?? this.probability,
          replyDate: replyDate,
          isOrganizer: isOrganizer ?? this.isOrganizer,
          lastSeenInfo: lastSeenInfo ?? this.lastSeenInfo,
          lastSeenChat: lastSeenChat ?? this.lastSeenChat,
          lastSeenGallery: lastSeenGallery ?? this.lastSeenGallery,
          notifications: notifications ?? this.notifications,
          hideEvent: hideEvent ?? this.hideEvent);

  final int userId;
  final int eventId;

  /// Whether the user is an admin of the event.
  final bool isOrganizer;

  /// Participation status of the user in the event/group.
  /// Like invitationReply but with an enum for improved clarity
  final ParticipationStatus participation;

  /// Probability percentage that the user will come.
  /// When defined, supposed to be between 0 and 100.
  final int? probability;

  /// If the user has replied, date of that reply.
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? replyDate;

  /// Last time the user visited the info tab of that event
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? lastSeenInfo;

  /// Last time the user visited the chat tab of that event
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? lastSeenChat;

  /// Last time the user visited the gallery tab of that event
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? lastSeenGallery;

  /// Whether the user wants to receive push notifications for the event
  final bool notifications;

  /// Whether to hide the event.
  /// If true, it will only be visible in the hidden events screen.
  final bool hideEvent;

  bool get isParticipant =>
      isOrganizer || participation == ParticipationStatus.yes;

  @override
  List<Object?> get props => [
        userId,
        eventId,
        isOrganizer,
        participation,
        probability,
        replyDate,
        lastSeenInfo,
        lastSeenChat,
        lastSeenGallery,
        notifications,
        hideEvent,
      ];
}
