import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pinput/pinput.dart';

import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/special_chat/bloc/special_chat_bloc.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

/// Custom input widget for the chat.
/// As is, it ressembles that of Messenger, with less icons to the left of the TextField.
/// While the text is empty, the user can send a like in one click.
/// As soon as the user has typed some text, the like button is replaced by a send button.
class CustomMessageInput extends StatefulWidget {
  const CustomMessageInput({super.key, this.eventId});
  final int? eventId;

  @override
  State<CustomMessageInput> createState() => _CustomMessageInputState();
}

class _CustomMessageInputState extends State<CustomMessageInput> {
  final _inputController = TextEditingController();
  String _text = '';
  bool _showImageOptions = true;
  bool _showTagList = false;
  String _tagQuery = '';
  int? _editedMessageId;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _inputController.addListener(_inputListener);
    if (widget.eventId != null) {
      String? draft = context.read<DraftsCubit>().state.drafts[widget.eventId];
      if (draft != null) {
        _inputController.text = draft;
        _inputController.moveCursorToEnd();
      }
    }
  }

  _inputListener() {
    setState(() {
      _text = _inputController.text;
      _showImageOptions = _text.isEmpty && _editedMessageId == null;
      _showTagList = _showTagList && _text.isNotEmpty;
      if (_showTagList) {
        _tagQuery = _text.substring(_text.lastIndexOf('@') + 1);
      }
    });
  }

  @override
  void dispose() {
    _inputController.removeListener(_inputListener);
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final bool isSpecialChat = widget.eventId == null;
    final field = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: TextField(
            controller: _inputController,
            focusNode: _focusNode,
            textCapitalization: TextCapitalization.sentences,
            minLines: 1,
            maxLines: 10,
            onChanged: (value) {
              if (value.endsWith('@')) {
                _tagQuery = '';
                _showTagList = true;
              } else if (value.endsWith(r'\s')) {
                _showTagList = false;
              }
              if (widget.eventId != null) {
                context.read<DraftsCubit>().saveDraft(widget.eventId!, _text);
              }
            },
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            contentInsertionConfiguration: ContentInsertionConfiguration(
                allowedMimeTypes: ['image/gif'],
                onContentInserted: (KeyboardInsertedContent content) {
                  final file =
                      XFile.fromData(content.data!, mimeType: content.mimeType);
                  final String? publicId = context
                      .read<EventsBloc>()
                      .state
                      .events[widget.eventId]
                      ?.publicId;
                  context.read<ChatsBloc>().add(ChatsSendMediaMessage(
                      file: file,
                      eventId: widget.eventId!,
                      publicId: publicId));
                }),
            decoration: InputDecoration(
              filled: true,
              fillColor: colors.surfaceContainerHighest,
              contentPadding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(25)),
              ),
              hintText: isSpecialChat ? localization.specialChatHint : "Aa",
              suffixIconColor: (_text.isEmpty && _editedMessageId != null)
                  ? getDisabledColor(context)
                  : colors.primary,
              suffixIcon: IconButton(
                  onPressed: _text.isEmpty &&
                          (isSpecialChat || _editedMessageId != null)
                      ? null
                      : () {
                          if (isSpecialChat) {
                            context
                                .read<SpecialChatBloc>()
                                .add(SpecialChatSendFeedback(_text));
                          } else if (_editedMessageId != null) {
                            context.read<ChatsBloc>().add(ChatsEditMessage(
                                widget.eventId!, _editedMessageId!, _text));
                          } else {
                            final text = _text.isNotEmpty ? _text : '👍';
                            context.read<ChatsBloc>().add(
                                ChatsSendTextMessage(widget.eventId!, text));
                          }
                          context
                              .read<DraftsCubit>()
                              .clearDraft(widget.eventId!);
                          _inputController.clear();
                        },
                  icon: Icon(isSpecialChat
                      ? Icons.send
                      : _editedMessageId != null
                          ? Icons.check_circle
                          : _text.isEmpty
                              ? Icons.thumb_up
                              : Icons.send)),
            )));
    return isSpecialChat
        ? SafeArea(child: field)
        : BlocListener<ChatsBloc, ChatsState>(
            listenWhen: (previous, current) =>
                (previous.repliedMessageId == null &&
                    current.repliedMessageId != null) ||
                (previous.editedMessageId != current.editedMessageId),
            listener: (context, state) {
              if (state.repliedMessageId != null) {
                _focusNode.requestFocus();
              } else {
                if (state.editedMessageId != null) {
                  final editedMessage = state.getMessageFromId(
                      eventId: widget.eventId!,
                      messageId: state.editedMessageId!);
                  if (editedMessage?.text != null) {
                    setState(() {
                      _editedMessageId = state.editedMessageId;
                      _inputController.text = editedMessage!.text!;
                    });
                  }
                  _focusNode.requestFocus();
                } else {
                  setState(() {
                    _editedMessageId = null;
                  });
                }
              }
            },
            child: Column(children: [
              _showTagList
                  ? TextFieldTapRegion(
                      child: UserTagList(
                      eventId: widget.eventId!,
                      query: _tagQuery,
                      onTap: (userId) {
                        setState(() {
                          _inputController.text =
                              '${_text.substring(0, _text.lastIndexOf('@'))}@${getUserName(context, userId)} ';
                          _showTagList = false;
                        });
                      },
                    ))
                  : const SizedBox.shrink(),
              MessageReplyWidget(widget.eventId!),
              Row(
                children: [
                  if (_showImageOptions)
                    IconButton(
                        color: colors.primary,
                        visualDensity: const VisualDensity(horizontal: -4),
                        onPressed: () => _shareImage(true),
                        icon: const Icon(Icons.photo_camera)),
                  if (_showImageOptions)
                    IconButton(
                        color: colors.primary,
                        visualDensity: const VisualDensity(horizontal: -4),
                        onPressed: () => _shareImage(false),
                        icon: const Icon(Icons.image)),
                  if (!_showImageOptions && _editedMessageId == null)
                    IconButton(
                        color: colors.primary,
                        visualDensity: const VisualDensity(horizontal: -4),
                        onPressed: () {
                          setState(() {
                            _showImageOptions = true;
                          });
                        },
                        icon: const Icon(Icons.keyboard_arrow_right)),
                  if (_editedMessageId != null)
                    IconButton(
                        onPressed: () {
                          context
                              .read<ChatsBloc>()
                              .add(const ChatsSetEditedMessageId(null));
                          setState(() {
                            _inputController.text = '';
                          });
                        },
                        icon: const Icon(Icons.cancel)),
                  Expanded(child: field)
                ],
              )
            ]));
  }

  void _shareImage(bool useCamera) async {
    final String? publicId =
        context.read<EventsBloc>().state.events[widget.eventId]?.publicId;
    final bloc = context.read<ChatsBloc>();
    try {
      XFile? pickedImage;
      if (useCamera) {
        pickedImage = await ImagePicker().pickImage(source: ImageSource.camera);
      } else {
        pickedImage = await ImagePicker().pickMedia();
      }
      if (pickedImage != null) {
        bloc.add(ChatsSendMediaMessage(
            file: pickedImage, eventId: widget.eventId!, publicId: publicId));
      }
    } on PlatformException {
      if (mounted) {
        openMediaPlatformExceptionDialog(
            context: context, useCamera: useCamera);
      }
    }
  }
}

class MessageReplyWidget extends StatelessWidget {
  const MessageReplyWidget(this.eventId, {super.key});
  final int eventId;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return BlocSelector<ChatsBloc, ChatsState, int?>(
        selector: (state) => state.repliedMessageId,
        builder: (contexte, repliedMessageId) {
          if (repliedMessageId == null) return const SizedBox.shrink();
          ChatMessage? repliedMessage = context
              .read<ChatsBloc>()
              .state
              .getMessageFromId(eventId: eventId, messageId: repliedMessageId);
          if (repliedMessage == null) return const SizedBox.shrink();
          return Container(
              decoration: const BoxDecoration(
                color: Color.fromARGB(59, 42, 42, 42),
              ),
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(6.0),
              child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                          Padding(
                              padding: const EdgeInsets.only(
                                  left: 6, right: 6, bottom: 6),
                              child: Text(
                                  localization.replyToUser(getUserName(
                                      context, repliedMessage.authorId,
                                      first: true)),
                                  textAlign: TextAlign.left,
                                  style:
                                      Theme.of(context).textTheme.bodySmall)),
                          Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: repliedMessage.text?.isNotEmpty ?? false
                                  ? Text(repliedMessage.text!, maxLines: 4)
                                  : Text(localization.image))
                        ])),
                    IconButton(
                        icon: const Icon(Icons.cancel),
                        onPressed: () {
                          context
                              .read<ChatsBloc>()
                              .add(const ChatsSetRepliedMessageId(null));
                        })
                  ]));
        });
  }
}

class UserTagList extends StatelessWidget {
  const UserTagList(
      {super.key,
      required this.eventId,
      required this.query,
      required this.onTap});
  final int eventId;
  final String query;
  final Function(int userId) onTap;

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final usersIds =
        context.read<UsersEventsBloc>().state.usersEvents[eventId]?.keys;
    if (usersIds == null) return const SizedBox.shrink();
    final users = context
        .read<UsersBloc>()
        .state
        .searchContacts(query, includeOnly: usersIds.toSet());
    users.sort((a, b) => a.fullname.diacriticCompareTo(b.fullname));
    return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screenSize.height * 0.3),
        child: SingleChildScrollView(
            child: Column(
                children: users
                    .map((user) => ListTile(
                          leading: UserAvatar(user.id),
                          title: Text(user.fullname),
                          onTap: () => onTap(user.id),
                        ))
                    .toList())));
  }
}
