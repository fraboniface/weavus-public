part of 'join_event_cubit.dart';

sealed class JoinEventState extends Equatable {
  const JoinEventState({this.event, this.userEvent});
  final EventModel? event;
  final UserEvent? userEvent;

  @override
  List<Object?> get props => [event];
}

final class JoinEventInitial extends JoinEventState {}

final class JoinEventFetched extends JoinEventState {
  const JoinEventFetched({super.event});
}

final class JoinEventNotAnId extends JoinEventState {}

final class JoinEventNotFound extends JoinEventState {}

final class JoinEventJoined extends JoinEventState {
  const JoinEventJoined({super.event, super.userEvent});
}

final class JoinEventJoinFailed extends JoinEventState {
  const JoinEventJoinFailed({super.event});
}
