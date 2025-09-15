part of 'polls_bloc.dart';

enum PollStatus {
  initial,
  loading,
  pollSuccess,
  pollDeleted,
  optionSuccess,
  optionDelete,
  error
}

class PollsState extends Equatable {
  const PollsState(
      {this.polls = const {},
      this.status = PollStatus.initial,
      this.justCreated,
      this.errorCounter = 0});

  PollsState copyWith(
          {Map<int, Map<int, Poll>>? polls,
          PollStatus? status,
          int? justCreated}) =>
      PollsState(
          polls: polls ?? this.polls,
          status: status ?? this.status,
          justCreated: justCreated, // set to null if not given
          errorCounter:
              status == PollStatus.error ? errorCounter + 1 : errorCounter);

  PollsState deletePoll({required int eventId, required int pollId}) =>
      copyWith(
          polls: Map.of(polls)
            ..update(
                eventId, (eventPolls) => Map.of(eventPolls)..remove(pollId)));

  PollsState addOrEditPoll(Poll poll) => copyWith(
      polls: Map.of(polls)
        ..update(
            poll.eventId, (eventPolls) => Map.of(eventPolls)..[poll.id] = poll,
            ifAbsent: () => {poll.id: poll}));

  /// Map<eventId, Map<pollId, Poll>>
  final Map<int, Map<int, Poll>> polls;

  final PollStatus status;

  /// Id of the poll that the user just created.
  /// Used to navigate to it automatically
  final int? justCreated;

  final int errorCounter;

  @override
  List<Object?> get props => [polls, status, justCreated, errorCounter];

  List<Poll> orderedPolls(int eventId) =>
      (polls[eventId]?.values.toList()
        ?..sort((a, b) => b.createdAt.compareTo(a.createdAt))) ??
      [];
}

final class PollsInitial extends PollsState {}
