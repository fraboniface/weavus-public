part of 'polls_bloc.dart';

sealed class PollsEvent extends Equatable {
  const PollsEvent();

  @override
  List<Object> get props => [];
}

final class PollsListenToGlobalSync extends PollsEvent {}

final class PollsListenToEventSync extends PollsEvent {}

final class PollsListenToPollsStream extends PollsEvent {}

final class PollsListenToOptionsStream extends PollsEvent {}

final class PollsListenToVotesStream extends PollsEvent {}

final class PollsCreate extends PollsEvent {
  final int eventId;
  final String title;
  final PollType pollType;
  final bool multipleChoice;
  final bool quantified;
  final List<PollOption> options;
  const PollsCreate(
      {required this.eventId,
      required this.title,
      required this.pollType,
      this.multipleChoice = true,
      this.quantified = false,
      this.options = const []});
}

final class PollsPatch extends PollsEvent {
  final int eventId;
  final int pollId;
  final String? title;
  final bool? open;
  final bool? multipleChoice;
  final bool? quantified;
  const PollsPatch(
      {required this.eventId,
      required this.pollId,
      this.title,
      this.open,
      this.multipleChoice,
      this.quantified});
}

final class PollsDelete extends PollsEvent {
  final int eventId;
  final int pollId;
  const PollsDelete({required this.eventId, required this.pollId});
}

final class PollsCreateOrEditOption extends PollsEvent {
  final int eventId;
  final int? pollId;
  final int? optionId;
  final String? name;
  final String? description;
  final String? location;
  final String? url;
  final String? imageUrl;
  final DateTime? start;
  final DateTime? end;
  final double? price;
  final String? currency;
  final int? quantity;
  const PollsCreateOrEditOption({
    required this.eventId,
    this.pollId,
    this.optionId,
    this.name,
    this.description,
    this.location,
    this.url,
    this.imageUrl,
    this.start,
    this.end,
    this.price,
    this.currency,
    this.quantity,
  });
}

final class PollsPatchOptionStatus extends PollsEvent {
  final int eventId;
  final int pollId;
  final int optionId;
  final PollOptionStatus status;
  const PollsPatchOptionStatus(
      {required this.eventId,
      required this.pollId,
      required this.optionId,
      required this.status});
}

final class PollsDeleteOption extends PollsEvent {
  final int eventId;
  final int pollId;
  final int optionId;
  const PollsDeleteOption(
      {required this.eventId, required this.pollId, required this.optionId});
}

final class PollsCreateOrEditVote extends PollsEvent {
  final int eventId;
  final int pollId;
  final int optionId;
  final int? userId;
  final int? quantity;
  const PollsCreateOrEditVote(
      {required this.eventId,
      required this.pollId,
      required this.optionId,
      this.userId,
      this.quantity});
}

final class PollsDeleteVote extends PollsEvent {
  final int eventId;
  final int pollId;
  final int optionId;
  final int userId;
  const PollsDeleteVote(
      {required this.eventId,
      required this.pollId,
      required this.optionId,
      required this.userId});
}
