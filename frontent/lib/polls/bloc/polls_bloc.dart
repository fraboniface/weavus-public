import 'package:equatable/equatable.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import 'package:app/events/events.dart';
import 'package:app/general/general.dart';
import 'package:app/polls/polls.dart';

part 'polls_event.dart';
part 'polls_state.dart';

class PollsBloc extends HydratedBloc<PollsEvent, PollsState> {
  PollsBloc(
      {required GlobalSyncRepository globalSyncRepository,
      required EventsRepository eventsRepository,
      required PollsRepository pollsRepository})
      : _pollsRepository = pollsRepository,
        _eventsRepository = eventsRepository,
        _globalSyncRepository = globalSyncRepository,
        super(PollsInitial()) {
    on<PollsListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.pollsStream,
          onData: (polls) => state.copyWith(
              polls: polls..removeWhere((key, value) => value.isEmpty)));
    });

    on<PollsListenToEventSync>((event, emit) async {
      await emit.forEach(_eventsRepository.pollsStream, onData: (eventPolls) {
        if (eventPolls.value?.isEmpty ?? true) {
          return state.copyWith(
              polls: Map<int, Map<int, Poll>>.of(state.polls)
                ..remove(eventPolls.key));
        } else {
          return state.copyWith(
              polls: Map<int, Map<int, Poll>>.of(state.polls)
                ..update(
                  eventPolls.key,
                  (value) => eventPolls.value!,
                  ifAbsent: () => eventPolls.value!,
                ));
        }
      });
    });

    on<PollsListenToPollsStream>((event, emit) async {
      await emit.forEach(_pollsRepository.pollsStream, onData: (record) {
        if (record.poll == null) {
          // delete poll
          // if it doesn't exist, do nothing
          if (state.polls[record.eventId]?[record.pollId] == null) return state;
          return state.deletePoll(
              eventId: record.eventId, pollId: record.pollId);
        } else {
          return state.addOrEditPoll(record.poll!);
        }
      });
    });

    on<PollsListenToOptionsStream>((event, emit) async {
      await emit.forEach(_pollsRepository.optionsStream, onData: (record) {
        // check that the poll exists
        final poll = state.polls[record.eventId]?[record.pollId];
        if (poll == null) return state;
        // from here on, we know that the poll exists
        PollOption? existing = poll.options[record.optionId];
        Poll? newPoll;
        if (record.option == null) {
          if (existing != null) {
            if (record.status != null) {
              // if status is given, set status
              newPoll = poll
                  .addOrEditOption(existing.copyWith(status: record.status));
            } else {
              // otherwise, remove option
              newPoll = poll.removeOption(record.optionId);
            }
          } else {
            return state;
          }
        } else {
          newPoll = poll.addOrEditOption(record.option!);
        }
        return state.copyWith(
            polls: Map.of(state.polls)
              ..update(
                  record.eventId,
                  (eventPolls) =>
                      Map.of(eventPolls)..[record.pollId] = newPoll!));
      });
    });

    on<PollsListenToVotesStream>((event, emit) async {
      await emit.forEach(_pollsRepository.votesStream, onData: (record) {
        // check that the poll and the option exist
        final poll = state.polls[record.eventId]?[record.pollId];
        if (poll == null) return state;
        final option = poll.options[record.optionId];
        if (option == null) return state;
        // option does exist
        PollOption? newOption;
        if (record.quantity == 0) {
          if (option.votes.containsKey(record.userId)) {
            newOption = option.removeVote(record.userId);
          } else {
            return state;
          }
        } else {
          newOption = option.addOrEditVote(record.userId, record.quantity);
          if (!poll.multipleChoice) {
            final newOptions = poll.options.map((id, op) => MapEntry(
                id,
                id == record.optionId
                    ? newOption!
                    : op.removeVote(record.userId)));
            return state.copyWith(
                polls: Map.of(state.polls)
                  ..update(
                      record.eventId,
                      (eventPolls) => Map.of(eventPolls)
                        ..update(record.pollId,
                            (poll) => poll.copyWith(options: newOptions))));
          }
        }
        return state.copyWith(
            polls: Map.of(state.polls)
              ..update(
                  record.eventId,
                  (eventPolls) => Map.of(eventPolls)
                    ..update(record.pollId,
                        (poll) => poll.addOrEditOption(newOption!))));
      });
    });

    on<PollsCreate>((event, emit) async {
      emit(state.copyWith(status: PollStatus.loading));
      final result = await _pollsRepository.createPoll(
          eventId: event.eventId,
          title: event.title,
          pollType: event.pollType,
          quantified: event.quantified,
          multipleChoice: event.multipleChoice,
          options: event.options);
      await result.when(
          (Poll poll) async => emit(state.addOrEditPoll(poll).copyWith(
              status: PollStatus.pollSuccess,
              justCreated: poll.id)), (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsPatch>((event, emit) async {
      emit(state.copyWith(status: PollStatus.loading));
      final result = await _pollsRepository.patchPoll(
          eventId: event.eventId,
          pollId: event.pollId,
          title: event.title,
          quantified: event.quantified,
          multipleChoice: event.multipleChoice);
      await result.when((success) async {
        final poll = state.polls[event.eventId]?[event.pollId];
        if (poll != null) {
          final newPoll = poll.copyWith(
              title: event.title,
              multipleChoice: event.multipleChoice,
              quantified: event.quantified,
              openedAt: event.open == true
                  ? Wrapped.value(DateTime.now().toUtc())
                  : null,
              closedAt: event.open == false
                  ? Wrapped.value(DateTime.now().toUtc())
                  : null);
          emit(state
              .addOrEditPoll(newPoll)
              .copyWith(status: PollStatus.pollSuccess));
        }
      }, (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsDelete>((event, emit) async {
      final result = await _pollsRepository.deletePoll(
          eventId: event.eventId, pollId: event.pollId);
      await result.when(
          (success) async => emit(state
              .deletePoll(eventId: event.eventId, pollId: event.pollId)
              .copyWith(status: PollStatus.pollDeleted)), (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsCreateOrEditOption>((event, emit) async {
      emit(state.copyWith(status: PollStatus.loading));
      final result = await _pollsRepository.createOrEditOption(
          eventId: event.eventId,
          pollId: event.pollId,
          optionId: event.optionId,
          name: event.name,
          description: event.description,
          location: event.location,
          url: event.url,
          imageUrl: event.imageUrl,
          start: event.start,
          end: event.end,
          price: event.price,
          currency: event.currency,
          quantity: event.quantity);
      await result.when(
          (success) async =>
              emit(state.copyWith(status: PollStatus.optionSuccess)),
          (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsPatchOptionStatus>((event, emit) async {
      final result = await _pollsRepository.patchOptionStatus(
          eventId: event.eventId,
          pollId: event.pollId,
          optionId: event.optionId,
          status: event.status);
      await result.when(
          (success) async =>
              emit(state.copyWith(status: PollStatus.optionSuccess)),
          (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsDeleteOption>((event, emit) async {
      final result = await _pollsRepository.deleteOption(
          eventId: event.eventId,
          pollId: event.pollId,
          optionId: event.optionId);
      await result.when(
          (success) async =>
              emit(state.copyWith(status: PollStatus.optionDelete)),
          (error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsCreateOrEditVote>((event, emit) async {
      final result = await _pollsRepository.createOrEditVote(
          eventId: event.eventId,
          pollId: event.pollId,
          optionId: event.optionId,
          userId: event.userId,
          quantity: event.quantity);
      await result.whenError((error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });

    on<PollsDeleteVote>((event, emit) async {
      final result = await _pollsRepository.deleteVote(
          eventId: event.eventId,
          pollId: event.pollId,
          optionId: event.optionId,
          userId: event.userId);
      await result.whenError((error) async {
        addError(error);
        emit(state.copyWith(status: PollStatus.error));
      });
    });
  }

  @override
  PollsState fromJson(Map<String, dynamic> json) => PollsState(
      polls: Map.of(json).map((key, value) => MapEntry(
              int.parse(key), <int, Poll>{
            for (var e in value.entries)
              int.parse(e.key): Poll.fromJson(e.value)
          })));

  @override
  Map<String, dynamic> toJson(PollsState state) => (Map.of(state.polls)
        ..removeWhere((key, value) => value.isEmpty))
      .map((key, value) => MapEntry(key.toString(),
          value.map((key, value) => MapEntry(key.toString(), value.toJson()))));

  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
  final PollsRepository _pollsRepository;
}
