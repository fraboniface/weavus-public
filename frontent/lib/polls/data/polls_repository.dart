import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'package:app/polls/polls.dart';

import 'poll_model.dart';

class PollsRepository {
  Stream<({int eventId, int pollId, Poll? poll})> get pollsStream =>
      _pollsController.stream;

  Stream<
      ({
        int eventId,
        int pollId,
        int optionId,
        PollOption? option,
        PollOptionStatus? status
      })> get optionsStream => _optionsController.stream;

  Stream<({int eventId, int pollId, int optionId, int userId, int? quantity})>
      get votesStream => _votesController.stream;

  void streamPoll(int eventId, int pollId, Poll? poll) =>
      _pollsController.sink.add((eventId: eventId, pollId: pollId, poll: poll));

  void streamOption(int eventId, int pollId, int optionId, PollOption? option,
          {PollOptionStatus? status}) =>
      _optionsController.sink.add((
        eventId: eventId,
        pollId: pollId,
        optionId: optionId,
        option: option,
        status: status
      ));

  void streamVote(
          int eventId, int pollId, int optionId, int userId, int? quantity) =>
      _votesController.sink.add((
        eventId: eventId,
        pollId: pollId,
        optionId: optionId,
        userId: userId,
        quantity: quantity
      ));

  Future<Result<Poll, Exception>> getPoll(int pollId,
      {bool stream = true}) async {
    var request = http.Request("GET", uri.resolve('poll/$pollId'));
    final result = await requestWrapper(request);
    return result.when((response) {
      final pollData = safeDecode(response.bodyBytes);
      final poll = Poll.fromJson(pollData);
      if (stream) {
        streamPoll(poll.eventId, poll.id, poll);
      }
      return Success(poll);
    }, (error) {
      return Error(error);
    });
  }

  /// Creates a poll with the given parameters.
  /// If options are given, their id and pollId will be ignored.
  /// This is to avoid creating an additional class PollOptionCreate.
  Future<Result<Poll, Exception>> createPoll(
      {required int eventId,
      required String title,
      required PollType pollType,
      bool multipleChoice = true,
      bool quantified = false,
      List<PollOption> options = const []}) async {
    final data = {
      'event_id': eventId,
      'title': title,
      'poll_type': pollType.name,
      'multiple_choice': multipleChoice,
      'quantified': quantified,
      'options': options
    };
    var request = http.Request("POST", uri.resolve('poll'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request, successCode: 201);
    return result.when((response) {
      final pollData = safeDecode(response.bodyBytes);
      final poll = Poll.fromJson(pollData);
      return Success(poll);
    }, (error) {
      return Error(error);
    });
  }

  /// Patches poll [pollId].
  ///
  /// Used to:
  /// - open ([open) = True) or close ([open) = False) the poll
  /// - change the poll's title
  /// - set the multipleChoice and quantified properties of the poll.
  /// Properties corresponding to null arguments will be left unchanged.
  ///
  /// Only returns a success signal, it is up to the application to modify the object.
  Future<Result<bool, Exception>> patchPoll(
      {required int eventId,
      required int pollId,
      String? title,
      bool? open,
      bool? multipleChoice,
      bool? quantified}) async {
    final data = <String, dynamic>{
      'event_id': eventId,
      'poll_id': pollId,
      if (title != null) 'title': title,
      if (open != null) 'open': open,
      if (multipleChoice != null) 'multiple_choice': multipleChoice,
      if (quantified != null) 'quantified': quantified,
    };
    var request = http.Request("PATCH", uri.resolve('poll'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request, successCode: 200);
    return result.when(
        (response) => const Success(true), (error) => Error(error));
  }

  /// Deletes poll with id [pollId]. [eventId] is provided for convenience.
  Future<Result<bool, Exception>> deletePoll({
    required int eventId,
    required int pollId,
  }) async {
    var request = http.Request("DELETE", uri.resolve('poll/$pollId'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when(
        (response) => const Success(true), (error) => Error(error));
  }

  /// Creates or edits a poll option.
  ///
  /// If [optionId] is non-null, then it will edit the option with that id.
  /// [pollId] will be ignored.
  ///
  /// If [optionId] is null, then it will create a new option named [name] on poll [pollId].
  /// [name] and [pollId] must be non-null.
  ///
  /// Also enforces [price] and [currency] to be either both null or both non-null.
  ///
  /// [eventId] is provided for convenience.
  Future<Result<PollOption, Exception>> createOrEditOption(
      {required int eventId,
      int? optionId,
      int? pollId,
      String? name,
      String? description,
      String? location,
      String? url,
      String? imageUrl,
      DateTime? start,
      DateTime? end,
      double? price,
      String? currency,
      int? quantity,
      bool stream = true}) async {
    final isCreate = optionId == null;
    if (isCreate) {
      if (name == null) {
        return Error(Exception("If id is null, then name must be non-null"));
      }
      if (pollId == null) {
        return Error(Exception("If id is null, then pollId must be non-null"));
      }
    }

    final data = <String, dynamic>{
      if (optionId != null) 'id': optionId,
      if (pollId != null) 'poll_id': pollId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (location != null) 'location': location,
      if (url != null) 'url': url,
      if (imageUrl != null) 'image_url': imageUrl,
      if (start != null) 'start': start.toString(),
      if (end != null) 'end': end.toString(),
      if (quantity != null) 'quantity': quantity,
    };
    if (price != null && currency != null) {
      data['price'] = price;
      data['currency'] = currency;
    } else if (!(price == null && currency == null)) {
      return Error(Exception(
          'Price and currency should be either both null or both non-null'));
    }
    final method = isCreate ? "POST" : "PUT";
    final successCode = isCreate ? 201 : 200;
    var request = http.Request(method, uri.resolve('poll/option'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request, successCode: successCode);
    return result.when((response) {
      final pollOptionData = safeDecode(response.bodyBytes);
      final option = PollOption.fromJson(pollOptionData);
      if (stream) {
        streamOption(eventId, option.pollId, option.id, option);
      }
      return Success(option);
    }, (error) => Error(error));
  }

  /// Sets the status of option [optionId] to [status].
  /// Only returns a success signal, it is up to the application to apply the change.
  Future<Result<bool, Exception>> patchOptionStatus({
    required int eventId,
    required int pollId,
    required int optionId,
    required PollOptionStatus status,
  }) async {
    final data = <String, dynamic>{
      'poll_id': pollId,
      'option_id': optionId,
      'status': status.name
    };
    var request = http.Request("PATCH", uri.resolve('poll/option'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request, successCode: 200);
    return result.when((response) {
      streamOption(eventId, pollId, optionId, null, status: status);
      return const Success(true);
    }, (error) => Error(error));
  }

  /// Deletes option with id [optionId].
  ///
  /// [eventId] and [pollId] are provided for convenience.
  Future<Result<bool, Exception>> deleteOption({
    required int eventId,
    required int pollId,
    required int optionId,
  }) async {
    var request = http.Request("DELETE", uri.resolve('poll/option/$optionId'));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((response) {
      streamOption(eventId, pollId, optionId, null);
      return const Success(true);
    }, (error) => Error(error));
  }

  /// Creates or edits a vote for option [optionId].
  ///
  /// The vote is from the current user if [userId] is null and from user [userId] otherwise.
  /// If [userId] is provided and different from the id of the current user,
  /// the current user must have admin rights on the event.
  ///
  /// If a vote of that user on option [optionId] already exists, then this function edits the vote.
  /// Otherwise, it creates a new vote.
  ///
  /// [eventId] and [pollId] are provided for convenience.
  Future<Result<bool, Exception>> createOrEditVote(
      {required int eventId,
      required int pollId,
      required int optionId,
      int? userId,
      int? quantity}) async {
    final data = {
      'poll_id': pollId,
      'option_id': optionId,
      if (userId != null) 'user_id': userId,
      if (quantity != null) 'quantity': quantity,
    };
    var request = http.Request("POST", uri.resolve('vote'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(data);
    final result = await requestWrapper(request);
    return result.when((response) {
      final vote = safeDecode(response.bodyBytes);
      streamVote(eventId, pollId, optionId, vote['user_id'], vote['quantity']);
      return const Success(true);
    }, (error) {
      return Error(error);
    });
  }

  /// Deletes vote of user [userId] on option [optionId].
  ///
  /// Unlike [createOrEditVote], the API does not return anything beyond the response status.
  /// So we have to pass [userId] to use [streamVote].
  Future<Result<bool, Exception>> deleteVote(
      {required int eventId,
      required int pollId,
      required int optionId,
      required int userId}) async {
    var request = http.Request(
        "DELETE",
        uri.resolve('vote').replace(queryParameters: {
          'option_id': optionId.toString(),
          'user_id': userId.toString()
        }));
    final result = await requestWrapper(request, successCode: 204);
    return result.when((response) {
      streamVote(eventId, pollId, optionId, userId, 0);
      return const Success(true);
    }, (error) => Error(error));
  }

  void dispose() {
    _pollsController.close();
    _optionsController.close();
    _votesController.close();
  }

  final _pollsController =
      StreamController<({int eventId, int pollId, Poll? poll})>.broadcast();

  final _optionsController = StreamController<
      ({
        int eventId,
        int pollId,
        int optionId,
        PollOption? option,
        PollOptionStatus? status
      })>.broadcast();

  final _votesController = StreamController<
      ({
        int eventId,
        int pollId,
        int optionId,
        int userId,
        int? quantity
      })>.broadcast();
}
