import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:ulid/ulid.dart';

import 'package:app/backend.dart';
import 'package:app/chats/chats.dart';
import 'package:app/expenses/data/expense_model.dart';
import 'package:app/general/general.dart';
import 'package:app/media/media.dart';
import 'package:app/extensions.dart';
import 'package:app/polls/polls.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

part 'event_model.g.dart';

class EventScreenArguments {
  final int eventId;
  final int initialIndex;
  EventScreenArguments(this.eventId, this.initialIndex);
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class Event extends Equatable {
  const Event({
    required this.id,
    required this.publicId,
    required this.title,
    required this.createdAt,
    this.currency = 'EUR',
    this.isGroup = false,
    this.parentId,
    this.coverMediaId,
    this.lastUpdated,
    this.updatedById,
    this.description,
    this.location,
    this.start,
    this.end,
    this.allDay = false,
    this.centralized = true,
    this.guestsCanInvite = true,
    this.guestsCanSeeGuests = true,
    this.guestsCanSendMessages = true,
    this.users = const [],
  });

  factory Event.fromJson(Map<String, dynamic> json) => _$EventFromJson(json);
  Map<String, dynamic> toJson() => _$EventToJson(this);

  final int id;

  /// Id of parent event/group, if any.
  /// If non-null, it means this object is a sub-event/sub-group of its parent.
  final int? parentId;

  /// Whether this object represents a permanent group instead of an event.
  /// It is false for events.
  /// We use the same implementation for groups and events because they are
  /// functionnaly almost equivalent.
  final bool isGroup;

  @JsonKey(fromJson: _publicIdFromJson)
  final String publicId;
  final String title;
  final int? coverMediaId;
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime createdAt;
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? lastUpdated;
  final int? updatedById;

  final String? description;
  final String? location;
  final DateTime? start;
  final DateTime? end;
  final bool allDay;

  final bool centralized;
  final bool guestsCanInvite;
  final bool guestsCanSeeGuests;
  final bool guestsCanSendMessages;

  final List<User> users;

  final String currency;

  @JsonKey(includeFromJson: false, includeToJson: false)
  String get link {
    final base64PublicId = base64UrlEncode(Ulid.parse(publicId).toBytes());
    return 'https://$deepLinksHost/e/$base64PublicId';
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  bool get hasDate => start != null;

  Event copyWith({
    Wrapped<int?>? coverMediaId,
    String? currency,
    bool? centralized,
    bool? guestsCanInvite,
    bool? guestsCanSeeGuests,
    bool? guestsCanSendMessages,
  }) =>
      Event(
        id: id,
        publicId: publicId,
        isGroup: isGroup,
        parentId: parentId,
        title: title,
        createdAt: createdAt,
        lastUpdated: lastUpdated,
        updatedById: updatedById,
        description: description,
        location: location,
        start: start,
        end: end,
        allDay: allDay,
        users: users,
        coverMediaId:
            coverMediaId != null ? coverMediaId.value : this.coverMediaId,
        currency: currency ?? this.currency,
        centralized: centralized ?? this.centralized,
        guestsCanInvite: guestsCanInvite ?? this.guestsCanInvite,
        guestsCanSeeGuests: guestsCanSeeGuests ?? this.guestsCanSeeGuests,
        guestsCanSendMessages:
            guestsCanSendMessages ?? this.guestsCanSendMessages,
      );

  @override
  List<Object?> get props => [
        id,
        publicId,
        isGroup,
        parentId,
        title,
        coverMediaId,
        description,
        location,
        start,
        end,
        currency,
        allDay,
        centralized,
        guestsCanInvite,
        guestsCanSeeGuests,
        guestsCanSendMessages,
        users,
      ];

  static String _publicIdFromJson(dynamic data) => Ulid.parse(data).toString();

  bool isUnread(DateTime? lastSeen, int currentUserId) {
    if (lastSeen == null) {
      return true;
    } else if (lastUpdated == null) {
      return false;
    } else {
      return lastUpdated!.isAfter(lastSeen) && updatedById != currentUserId;
    }
  }
}

@JsonSerializable(
    fieldRename: FieldRename.snake, includeIfNull: false, createToJson: false)
class EventModel extends Event {
  final Media? cover;

  @JsonKey(fromJson: _eventUsersFromJson)
  final Map<int, UserEvent> eventUsers;

  final List<ChatMessage> messages;

  @JsonKey(fromJson: _mediaMapFromJson)
  final Map<int, Media> media;

  @JsonKey(fromJson: _expensesFromJson)
  final Map<int, Expense> expenses;

  @JsonKey(fromJson: _pollsFromJson)
  final Map<int, Poll> polls;

  const EventModel(
      {required super.id,
      required super.publicId,
      required super.title,
      required super.createdAt,
      required super.currency,
      required super.isGroup,
      super.parentId,
      super.coverMediaId,
      super.description,
      super.location,
      super.start,
      super.end,
      super.users = const [],
      super.lastUpdated,
      super.updatedById,
      super.allDay,
      super.centralized,
      super.guestsCanInvite,
      super.guestsCanSeeGuests,
      super.guestsCanSendMessages,
      this.cover,
      this.eventUsers = const {},
      this.messages = const [],
      this.media = const {},
      this.expenses = const {},
      this.polls = const {}});

  factory EventModel.fromJson(Map<String, dynamic> json) =>
      _$EventModelFromJson(json);

  static Map<int, UserEvent> _eventUsersFromJson(List<dynamic> data) =>
      <int, UserEvent>{for (var r in data) r['user_id']: UserEvent.fromJson(r)};

  static Map<int, Media> _mediaMapFromJson(List<dynamic> data) =>
      <int, Media>{for (var m in data) m['id']: Media.fromJson(m)};

  static Map<int, Expense> _expensesFromJson(List<dynamic> data) =>
      <int, Expense>{for (var e in data) e['id']: Expense.fromJson(e)};

  static Map<int, Poll> _pollsFromJson(List<dynamic> data) =>
      <int, Poll>{for (var e in data) e['id']: Poll.fromJson(e)};
}
