import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'package:app/special_chat/data/special_message_model.dart';

class SpecialChatRepository {
  Stream<SpecialMessage> get stream => _controller.stream;

  Future<Result<bool, Exception>> post(String text, DateTime sentAt) async {
    final feedback = {'text': text, 'sent_at': sentAt.toString()};
    final request = http.Request("POST", uri.resolve('special-message'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(feedback);
    final result = await requestWrapper(request, successCode: 201);
    return result.when(
        (response) => const Success(true), (error) => Error(error));
  }

  void markAsRead() {
    final request =
        http.Request("PATCH", uri.resolve('special-chat/mark-as-read'));
    requestWrapper(request);
  }

  void receiveMessage(Map<String, dynamic> data) {
    data['from_user'] = false;
    if (data['category'] == 'announcement') {
      data['text'] = "${data['title']}\n\n${data['body']}";
    } else {
      data['text'] = data['body'];
    }
    final message = SpecialMessage.fromJson(data);
    _controller.sink.add(message);
  }

  final _controller = StreamController<SpecialMessage>();
}
