import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

import 'package:app/extensions.dart';
import 'package:app/general/wrappers.dart';

part 'poll_model.g.dart';

enum PollType {
  @JsonValue('standard')
  standard,
  @JsonValue('date')
  date,
  @JsonValue('notes')
  notes,
  @JsonValue('todo')
  todo,
  @JsonValue('teams')
  teams,
}

enum PollOptionStatus {
  @JsonValue('initial')
  initial,
  @JsonValue('selected')
  selected,
  @JsonValue('discarded')
  discarded,
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class Poll extends Equatable {
  const Poll(
      {required this.id,
      required this.eventId,
      required this.creatorId,
      required this.createdAt,
      required this.title,
      this.pollType = PollType.standard,
      this.multipleChoice = true,
      this.quantified = false,
      this.anonymous = false,
      this.openedAt,
      this.closedAt,
      this.options = const {}});

  factory Poll.fromJson(Map<String, dynamic> json) => _$PollFromJson(json);
  Map<String, dynamic> toJson() => _$PollToJson(this);

  Poll copyWith(
          {String? title,
          bool? multipleChoice,
          bool? quantified,
          Wrapped<DateTime?>? openedAt,
          Wrapped<DateTime?>? closedAt,
          Map<int, PollOption>? options}) =>
      Poll(
          id: id,
          eventId: eventId,
          creatorId: creatorId,
          createdAt: createdAt,
          pollType: pollType,
          title: title ?? this.title,
          multipleChoice: multipleChoice ?? this.multipleChoice,
          quantified: quantified ?? this.quantified,
          openedAt: openedAt != null ? openedAt.value : this.openedAt,
          closedAt: closedAt != null ? closedAt.value : this.closedAt,
          options: options ?? this.options);

  Poll removeOption(int optionId) =>
      copyWith(options: Map.of(options)..remove(optionId));

  Poll addOrEditOption(PollOption option) =>
      copyWith(options: Map.of(options)..[option.id] = option);

  final int id;
  final int eventId;
  final int creatorId;
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime createdAt;

  final String title;
  final PollType pollType;
  final bool multipleChoice;
  final bool quantified;
  final bool anonymous;

  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? openedAt;
  @JsonKey(fromJson: DateTimeExtension.tryParseUtc)
  final DateTime? closedAt;

  @JsonKey(fromJson: _optionsFromJson, toJson: _optionsToJson)
  final Map<int, PollOption> options;

  List<PollOption> get orderedOptions =>
      options.values.toList()..sort((a, b) => a.id.compareTo(b.id));

  @override
  List<Object?> get props => [
        id,
        eventId,
        creatorId,
        title,
        pollType,
        multipleChoice,
        quantified,
        anonymous,
        openedAt,
        closedAt,
        options
      ];

  static Map<int, PollOption> _optionsFromJson(List<dynamic> data) =>
      <int, PollOption>{for (var r in data) r['id']: PollOption.fromJson(r)};

  static List<dynamic> _optionsToJson(Map<int, PollOption> options) =>
      [for (var o in options.values) o.toJson()];
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class PollOption extends Equatable {
  const PollOption(
      {required this.id,
      required this.pollId,
      required this.name,
      this.status = PollOptionStatus.initial,
      this.votes = const {},
      this.description,
      this.location,
      this.url,
      this.imageUrl,
      this.price,
      this.currency,
      this.start,
      this.end,
      this.quantity});

  factory PollOption.fromJson(Map<String, dynamic> json) =>
      _$PollOptionFromJson(json);
  Map<String, dynamic> toJson() => _$PollOptionToJson(this);

  PollOption copyWith(
          {String? name,
          PollOptionStatus? status,
          Map<int, int?>? votes,
          Wrapped<String?>? description,
          Wrapped<String?>? location,
          Wrapped<String?>? url,
          Wrapped<String?>? imageUrl,
          Wrapped<DateTime?>? start,
          Wrapped<DateTime?>? end,
          Wrapped<double?>? price,
          Wrapped<String?>? currency,
          Wrapped<int?>? quantity}) =>
      PollOption(
        id: id,
        pollId: pollId,
        name: name ?? this.name,
        status: status ?? this.status,
        votes: votes ?? this.votes,
        description: description != null ? description.value : this.description,
        location: location != null ? location.value : this.location,
        url: url != null ? url.value : this.url,
        imageUrl: imageUrl != null ? imageUrl.value : this.imageUrl,
        start: start != null ? start.value : this.start,
        end: end != null ? end.value : this.end,
        price: price != null ? price.value : this.price,
        currency: currency != null ? currency.value : this.currency,
        quantity: quantity != null ? quantity.value : this.quantity,
      );

  PollOption removeVote(int userId) =>
      copyWith(votes: Map.of(votes)..remove(userId));

  PollOption addOrEditVote(int userId, [int? voteQuantity]) =>
      copyWith(votes: Map.of(votes)..[userId] = voteQuantity);

  final int id;
  final int pollId;
  final String name;
  final PollOptionStatus status;

  /// Map userId -> quantity, where quantity can be null.
  /// The presence of userId in the keys means the user with id userId
  /// has voted for this option.
  @JsonKey(fromJson: _votesFromJson, toJson: _votesToJson)
  final Map<int, int?> votes;

  final String? description;
  final String? location;
  final String? url;
  final String? imageUrl;
  final double? price;
  final String? currency;

  // start and end are not UTC for now
  final DateTime? start;
  final DateTime? end;

  final int? quantity;

  @override
  List<Object?> get props => [
        id,
        pollId,
        name,
        status,
        votes,
        description,
        location,
        url,
        imageUrl,
        price,
        currency,
        start,
        end,
        quantity
      ];

  static Map<int, int?> _votesFromJson(List<dynamic> data) =>
      <int, int?>{for (var r in data) r['user_id']: r['quantity']};

  static List<dynamic> _votesToJson(Map<int, int?> votes) => [
        for (var e in votes.entries) {'user_id': e.key, 'quantity': e.value}
      ];
}
