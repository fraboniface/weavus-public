import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:linkify/linkify.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

import 'package:app/chats/chats.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/utils.dart';

const _urlLinkifier = UrlLinkifier();
const _emailLinkifier = EmailLinkifier();

class MessageWithRepliedAndReactions extends StatefulWidget {
  const MessageWithRepliedAndReactions(
      {super.key,
      required this.message,
      required this.controller,
      this.isFirst = true,
      this.isLast = true});
  final ChatMessage message;
  final AutoScrollController controller;
  final bool isFirst;
  final bool isLast;

  @override
  State<MessageWithRepliedAndReactions> createState() =>
      _MessageWithRepliedAndReactionsState();
}

class _MessageWithRepliedAndReactionsState
    extends State<MessageWithRepliedAndReactions> {
  bool _showTime = false;

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final authorIsUser = context.read<UsersBloc>().userId == message.authorId;
    final localization = AppLocalizations.of(context)!;
    final theme = ChatTheme.of(context);
    double replyHeight = 0;
    ChatMessage? repliedMessage;
    if (message.repliedMessageId != null) {
      repliedMessage = context.read<ChatsBloc>().state.getMessageFromId(
          eventId: message.eventId, messageId: message.repliedMessageId!);
      if (repliedMessage != null) {
        if (repliedMessage.messageType == MessageType.deleted) {
          repliedMessage =
              repliedMessage.deleteAndReplaceWith(localization.messageDeleted);
        }
        replyHeight = _getReplyBubbleHeight(context, repliedMessage);
      }
    }

    Widget mainMessageWidget =
        MessageWidget(message, isFirst: widget.isFirst, isLast: widget.isLast);

    if (_showTime) {
      final locale = Localizations.localeOf(context).toString();
      final format = DateFormat.Hm(locale);
      final timeWidget = Text(
        format.format(message.savedAt.toLocal()),
        style: TextStyle(
          color: theme.timeInfoColor,
          fontSize: theme.timeInfoFontsize,
        ),
      );
      const padding = Padding(padding: EdgeInsets.all(5));
      if (authorIsUser) {
        mainMessageWidget = Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [timeWidget, padding, mainMessageWidget]);
      } else {
        mainMessageWidget =
            Row(children: [mainMessageWidget, padding, timeWidget]);
      }
    }

    final swipablewidget = Stack(
      clipBehavior: Clip.none,
      children: [
        // Bubble of the replied-to message
        if (repliedMessage != null)
          Align(
              alignment:
                  authorIsUser ? Alignment.centerRight : Alignment.centerLeft,
              child: RepliedToWidget(
                repliedMessage,
                controller: widget.controller,
                alignRight: authorIsUser,
              )),

        // Main message bubble
        Padding(
            padding: EdgeInsets.only(
                bottom: (message.reactions.isNotEmpty)
                    ? theme.bottomPaddingIfReactions
                    : 0),
            child: GestureDetector(
                onTap: () {
                  setState(() {
                    _showTime = !_showTime;
                  });
                },
                onDoubleTap: () {
                  context.read<ChatsBloc>().add(ChatsSendReaction(
                      messageId: message.id,
                      userId: context.read<UsersBloc>().userId!,
                      eventId: message.eventId,
                      emoji: '👍'));
                },
                onLongPress: () {
                  if (message.messageType != MessageType.deleted &&
                      message.eventId > 0) {
                    showDialog(
                        context: context,
                        builder: (newContext) => UserTagLinkifierHolder(
                            linkifier:
                                UserTagLinkifierHolder.of(context).linkifier,
                            child: MessageLongPressDialog(message)));
                  }
                },
                child: Align(
                    alignment: authorIsUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                        padding: EdgeInsets.only(top: replyHeight),
                        child: mainMessageWidget)))),

        // List of emoji reactions in a bubble
        if (message.reactions.isNotEmpty)
          Positioned(
              bottom: 0,
              right: authorIsUser ? 0 : null,
              child: MessageReactionsBubble(message: message))
      ],
    );
    if (message.messageType == MessageType.deleted) {
      return swipablewidget;
    }
    return SwipeToReply(
        onSwipe: () =>
            context.read<ChatsBloc>().add(ChatsSetRepliedMessageId(message.id)),
        authorIsUser: authorIsUser,
        child: swipablewidget);
  }

  int _getNumberOfLines(String text,
      {required TextStyle style,
      required double maxWidth,
      required int maxLines}) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: maxLines,
      textDirection: ui.TextDirection.ltr,
    );
    textPainter.layout(maxWidth: maxWidth);
    return textPainter.computeLineMetrics().length;
  }

  double _getReplyBubbleHeight(BuildContext context, ChatMessage msg) {
    final theme = ChatTheme.of(context);
    final maxWidth = MediaQuery.of(context).size.width;
    final maxHeight = MediaQuery.of(context).size.height;
    switch (msg.messageType) {
      case MessageType.text || MessageType.deleted:
        {
          final numLines = _getNumberOfLines(msg.text!,
              style: TextStyle(fontSize: theme.repliedMessageFontSize),
              maxWidth: maxWidth * 0.5,
              maxLines: theme.maxLineInReply);
          final repliedToHeight =
              theme.repliedMessageInfoFontSize * theme.textHeight * numLines;
          final padding = 2 * theme.textPaddingValue;
          final margin = 2 * theme.textMarginValue;
          return repliedToHeight +
              padding +
              margin +
              theme.repliedMessageInfoFontSize -
              theme.overlapReply;
        }
      case MessageType.image || MessageType.video:
        {
          if (msg.mediaId == null) return 0;
          final Media? media = context
              .read<MediaBloc>()
              .state
              .getMediaWithId(eventId: msg.eventId, mediaId: msg.mediaId!);
          final MediaVersion? version =
              (media?.thumbnail ?? media?.light ?? media?.original);
          if (version == null) return 0;
          final width = maxWidth * theme.imageWidthRatioReply;
          final height = maxHeight * theme.imageHeightRatioReply;
          final factor = version.width! < width ? 1 : width / version.width!;
          final otherHeight = (factor * version.height!).toDouble();
          return min(height, otherHeight);
        }
      default:
        return 0;
    }
  }
}

/// For Messenger-like swipe to reply.
///
/// [onSwipe] is called on right swipe for messages not from the current user ([authorIsUser] = false)
/// and on left swipe otherwise ([authorIsUser] = true)
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({
    super.key,
    required this.child,
    required this.onSwipe,
    required this.authorIsUser,
    this.threshold = 0.2,
  });
  final Function() onSwipe;
  final double threshold;
  final bool authorIsUser;
  final Widget child;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply> {
  double offset = 0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final children = [
      offset.abs() / screenWidth > widget.threshold / 2
          ? Icon(
              Icons.reply,
              color: offset.abs() / screenWidth < widget.threshold
                  ? Colors.grey
                  : null,
            )
          : const SizedBox.shrink(),
      Expanded(
          child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              transform: Matrix4.translationValues(offset, 0, 0),
              child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      offset += details.delta.dx;
                      offset =
                          widget.authorIsUser ? min(offset, 0) : max(offset, 0);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (offset.abs() / screenWidth > widget.threshold) {
                      widget.onSwipe();
                    }
                    setState(() {
                      offset = 0;
                    });
                  },
                  child: widget.child)))
    ];

    return Row(
        children: widget.authorIsUser ? children.reversed.toList() : children);
  }
}

class RepliedToWidget extends StatelessWidget {
  const RepliedToWidget(this.repliedMessage,
      {super.key, required this.controller, required this.alignRight});
  final ChatMessage repliedMessage;
  final AutoScrollController controller;
  final bool alignRight;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final theme = ChatTheme.of(context);
    return Column(
        crossAxisAlignment:
            alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(padding: EdgeInsets.only(top: 4)),
          Text(
              localization.replyToUser(
                  getUserName(context, repliedMessage.authorId, first: true)),
              style: TextStyle(
                  height: theme.textHeight,
                  fontSize: theme.repliedMessageInfoFontSize,
                  color: theme.replyIntroTextColor)),
          GestureDetector(
              onTap: () => controller.scrollToIndex(repliedMessage.id,
                  preferPosition: AutoScrollPosition.middle,
                  duration: const Duration(milliseconds: 200)),
              child: MessageWidget(repliedMessage,
                  isReply: true, isForDialog: false))
        ]);
  }
}

class MessageWidget extends StatelessWidget {
  MessageWidget(
    this.message, {
    super.key,
    this.isReply = false,
    this.isForDialog = false,
    this.isFirst = true,
    this.isLast = true,
  });
  final ChatMessage message;
  final bool isReply;
  final bool isForDialog;
  bool isFirst;
  bool isLast;

  @override
  Widget build(BuildContext context) {
    final authorIsUser = context.read<UsersBloc>().userId == message.authorId;
    const radius = Radius.circular(16);
    var border = BorderRadius.only(
      topLeft: authorIsUser
          ? radius
          : isFirst
              ? radius
              : Radius.zero,
      topRight: authorIsUser
          ? isFirst
              ? radius
              : Radius.zero
          : radius,
      bottomLeft: authorIsUser
          ? radius
          : isLast
              ? radius
              : Radius.zero,
      bottomRight: authorIsUser
          ? isLast
              ? radius
              : Radius.zero
          : radius,
    );
    const defaultWidget = SizedBox.shrink();
    switch (message.messageType) {
      case MessageType.text:
        return TextMessageWidget(message,
            border: border, isReply: isReply, isForDialog: isForDialog);
      case MessageType.unknown:
        return defaultWidget;
      case MessageType.deleted:
        return DeletedMessageWidget(message, isReply: isReply, border: border);
      case MessageType.image || MessageType.video:
        return ImageMessageWidget(message,
            isReply: isReply, isForDialog: isForDialog, border: border);
      case MessageType.audio:
        return defaultWidget;
    }
  }
}

class DeletedMessageWidget extends StatelessWidget {
  const DeletedMessageWidget(this.message,
      {super.key, required this.border, this.isReply = false});
  final ChatMessage message;
  final bool isReply;
  final BorderRadius border;

  @override
  Widget build(BuildContext context) {
    if (isReply) {
      return TextMessageWidget(message, border: border, isReply: isReply);
    }
    final theme = ChatTheme.of(context);
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            border: Border.all(color: theme.colorDeletedMessage),
            borderRadius: border),
        child: Text(
          AppLocalizations.of(context)!.messageDeleted,
          style: TextStyle(
            color: theme.colorDeletedMessage,
            fontSize: theme.fontDeletedMessage,
          ),
        ));
  }
}

class TextMessageWidget extends StatelessWidget {
  const TextMessageWidget(
    this.message, {
    super.key,
    required this.border,
    this.isReply = false,
    this.isForDialog = false,
  });
  final ChatMessage message;
  final bool isReply;
  final bool isForDialog;
  final BorderRadius border;

  @override
  Widget build(BuildContext context) {
    final authorIsUser = context.read<UsersBloc>().userId == message.authorId;
    final onlyEmoji = _isOnlyEmojis(message.text!);
    final theme = ChatTheme.of(context);
    final MyUserTagLinkifier? userTagLinkifier =
        UserTagLinkifierHolder.maybeOf(context)?.linkifier;
    final mainWidget = Container(
      constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width *
              ((isReply || isForDialog) ? 0.5 : 0.7)),
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12),
      decoration: onlyEmoji
          ? null
          : BoxDecoration(
              color: isReply
                  ? theme.boxColor.withOpacity(0.6)
                  : authorIsUser
                      ? theme.authorBoxColor
                      : theme.boxColor,
              borderRadius: border),
      child: CustomLinkify(
        text: message.text!,
        linkifiers: [
          _urlLinkifier,
          _emailLinkifier,
          if (userTagLinkifier != null) userTagLinkifier
        ],
        onOpen: (link) async =>
            link is UserTagElement ? null : openLink(link.url),
        linkStyle: TextStyle(
            color: authorIsUser ? theme.authorLinkColor : theme.linkColor,
            decoration: TextDecoration.underline,
            decorationColor:
                authorIsUser ? theme.authorLinkColor : theme.linkColor,
            decorationThickness: 2),
        tagStyle: TextStyle(
            color: authorIsUser ? theme.authorLinkColor : theme.linkColor,
            fontWeight: FontWeight.bold),
        style: TextStyle(
            height: theme.textHeight,
            color: isReply
                ? theme.replyTextColor
                : authorIsUser
                    ? theme.authorTextColor
                    : theme.textColor,
            fontSize: isReply
                ? theme.repliedMessageFontSize
                : onlyEmoji
                    ? theme.emojiMessageFontSize
                    : theme.fontSize),
        maxLines: isReply ? theme.maxLineInReply : null,
      ),
    );

    if (!message.modified || isReply) {
      return mainWidget;
    }
    const padding = Padding(padding: EdgeInsets.all(5));
    final edited = Text(
      AppLocalizations.of(context)!.messageEdited,
      style: TextStyle(
        color: theme.timeInfoColor,
        fontSize: theme.timeInfoFontsize,
      ),
    );
    if (authorIsUser) {
      return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [edited, padding, mainWidget]);
    } else {
      return Row(children: [mainWidget, padding, edited]);
    }
  }

  bool _isOnlyEmojis(String input) {
    RegExp regex = RegExp(
        r'(?:[\u00A9\u00AE\u203C\u2049\u2122\u2139\u2194-\u2199\u21A9-\u21AA\u231A-\u231B\u2328\u23CF\u23E9-\u23F3\u23F8-\u23FA\u24C2\u25AA-\u25AB\u25B6\u25C0\u25FB-\u25FE\u2600-\u2604\u260E\u2611\u2614-\u2615\u2618\u261D\u2620\u2622-\u2623\u2626\u262A\u262E-\u262F\u2638-\u263A\u2640\u2642\u2648-\u2653\u2660\u2663\u2665-\u2666\u2668\u267B\u267F\u2692-\u2697\u2699\u269B-\u269C\u26A0-\u26A1\u26AA-\u26AB\u26B0-\u26B1\u26BD-\u26BE\u26C4-\u26C5\u26C8\u26CE-\u26CF\u26D1\u26D3-\u26D4\u26E9-\u26EA\u26F0-\u26F5\u26F7-\u26FA\u26FD\u2702\u2705\u2708-\u270D\u270F\u2712\u2714\u2716\u271D\u2721\u2728\u2733-\u2734\u2744\u2747\u274C\u274E\u2753-\u2755\u2757\u2763-\u2764\u2795-\u2797\u27A1\u27B0\u27BF\u2934-\u2935\u2B05-\u2B07\u2B1B-\u2B1C\u2B50\u2B55\u3030\u303D\u3297\u3299]|(?:\uD83C[\uDC04\uDCCF\uDD70-\uDD71\uDD7E-\uDD7F\uDD8E\uDD91-\uDD9A\uDDE6-\uDDFF\uDE01-\uDE02\uDE1A\uDE2F\uDE32-\uDE3A\uDE50-\uDE51\uDF00-\uDF21\uDF24-\uDF93\uDF96-\uDF97\uDF99-\uDF9B\uDF9E-\uDFF0\uDFF3-\uDFF5\uDFF7-\uDFFF]|\uD83D[\uDC00-\uDCFD\uDCFF-\uDD3D\uDD49-\uDD4E\uDD50-\uDD67\uDD6F-\uDD70\uDD73-\uDD7A\uDD87\uDD8A-\uDD8D\uDD90\uDD95-\uDD96\uDDA4-\uDDA5\uDDA8\uDDB1-\uDDB2\uDDBC\uDDC2-\uDDC4\uDDD1-\uDDD3\uDDDC-\uDDDE\uDDE1\uDDE3\uDDE8\uDDEF\uDDF3\uDDFA-\uDE4F\uDE80-\uDEC5\uDECB-\uDED2\uDEE0-\uDEE5\uDEE9\uDEEB-\uDEEC\uDEF0\uDEF3-\uDEF6]|\uD83E[\uDD10-\uDD1E\uDD20-\uDD27\uDD30\uDD33-\uDD3A\uDD3C-\uDD3E\uDD40-\uDD45\uDD47-\uDD4B\uDD50-\uDD5E\uDD80-\uDD91\uDDC0]))');
    return regex.allMatches(input).map((match) => match.group(0)).join() ==
        input;
  }
}

class ImageMessageWidget extends StatelessWidget {
  const ImageMessageWidget(
    this.message, {
    super.key,
    required this.border,
    this.isReply = false,
    this.isForDialog = false,
  });
  final ChatMessage message;
  final bool isReply;
  final bool isForDialog;
  final BorderRadius border;

  @override
  Widget build(BuildContext context) {
    if (message.mediaId == null) return const SizedBox.shrink();
    final Media? media = context
        .read<MediaBloc>()
        .state
        .getMediaWithId(eventId: message.eventId, mediaId: message.mediaId!);
    if (media == null ||
        (media.mediaType == Medium.video && media.thumbnail == null)) {
      return const SizedBox.shrink();
    }
    final MediaVersion? version =
        (media.thumbnail ?? media.light ?? media.original);
    if (version == null) {
      return DeletedMessageWidget(message, border: border);
    }
    final theme = ChatTheme.of(context);
    double maxWidth = MediaQuery.of(context).size.width *
        (isReply ? theme.imageWidthRatioReply : theme.imageWidthRatio);
    double? maxHeight = MediaQuery.of(context).size.height *
        (isForDialog || isReply
            ? theme.imageHeightRatioReply
            : theme.imageHeightRatio);
    return GestureDetector(
        behavior: HitTestBehavior.deferToChild,
        onTap: isReply
            ? null
            : () async {
                var tempGalleryCubit = GalleryCubit(
                    eventId: message.eventId,
                    mediaRepository: context.read<MediaRepository>());
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => ChatGallery(
                              message: message,
                              cubit: tempGalleryCubit,
                            )));
                tempGalleryCubit.close();
              },
        child: ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
            child: ClipRRect(
              borderRadius: border,
              child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(isReply
                          ? ChatTheme.of(context).opacityReplyImage
                          : 1),
                      BlendMode.dstATop),
                  child: Stack(alignment: Alignment.center, children: [
                    CachedNetworkImage(
                        imageUrl: version.url,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Icon(Icons.play_arrow,
                            color: Theme.of(context).disabledColor),
                        errorWidget: (context, url, error) => Icon(Icons.error,
                            color: Theme.of(context).colorScheme.error)),
                    message.messageType == MessageType.video
                        ? const Icon(Icons.play_arrow,
                            color: Colors.white, size: 50)
                        : const SizedBox.shrink()
                  ])),
            )));
  }
}

class ChatGallery extends StatelessWidget {
  const ChatGallery({super.key, required this.message, required this.cubit});
  final ChatMessage message;
  final GalleryCubit cubit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    var mediaList = context.select<MediaBloc, List<Media>>((bloc) => bloc
        .state.galleries[message.eventId]!.values
        .where((element) => element.inMessage)
        .toList());
    mediaList.sort((a, b) => a.uploadedAt.compareTo(b.uploadedAt));
    int index =
        mediaList.indexWhere((element) => element.id == message.mediaId);
    return BlocListener<GalleryCubit, GalleryState>(
        bloc: cubit,
        listener: (context, state) {
          switch (state) {
            case MediaDeleted _:
              showInfoSnackBar(localization.fileDeleted, messenger);
              break;
            case MediaDeleteFailed _:
              showErrorSnackBar(localization.deleteFailed, messenger, colors);
              break;
            case MediaDownloadComplete _:
              showInfoSnackBar(localization.downloadComplete, messenger);
              break;
            default:
          }
        },
        child: FullScreenGallery(
            eventId: message.eventId,
            mediaList: mediaList,
            currentIndex: index,
            galleryCubit: cubit));
  }
}

class MessageLongPressDialog extends StatelessWidget {
  const MessageLongPressDialog(this.message, {super.key});
  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final authorIsUser = context.read<UsersBloc>().userId == message.authorId;
    return ChatTheme(
        theme: Theme.of(context),
        child: Dialog(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // Message bubble
                ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height / 3),
                    child: SingleChildScrollView(
                        child: MessageWidget(message,
                            isReply: false, isForDialog: true))),
                // Top row container with emoji reactions
                const SizedBox(height: 16),
                EmojiReactionRow(
                    onTap: (emoji) {
                      context.read<ChatsBloc>().add(ChatsSendReaction(
                          messageId: message.id,
                          userId: context.read<UsersBloc>().userId!,
                          eventId: message.eventId,
                          emoji: emoji));
                      Navigator.pop(context);
                    },
                    message: message),
                const SizedBox(height: 8),
                // List of tiles with actions at the bottom
                ListTile(
                  leading: const Icon(Icons.reply),
                  title: Text(localization.replyToMessageOption),
                  onTap: () {
                    context
                        .read<ChatsBloc>()
                        .add(ChatsSetRepliedMessageId(message.id));
                    Navigator.pop(context);
                  },
                ),
                if (message.messageType == MessageType.text)
                  ListTile(
                    leading: const Icon(Icons.copy),
                    title: Text(localization.copy),
                    onTap: () {
                      if (message.messageType == MessageType.text) {
                        Clipboard.setData(ClipboardData(text: message.text!));
                      }
                      Navigator.pop(context);
                      showInfoSnackBar(localization.messageCopied,
                          ScaffoldMessenger.of(context));
                    },
                  ),
                if (message.messageType == MessageType.text && authorIsUser)
                  ListTile(
                    leading: const Icon(Icons.edit),
                    title: Text(localization.edit),
                    onTap: () {
                      context
                          .read<ChatsBloc>()
                          .add(ChatsSetEditedMessageId(message.id));
                      Navigator.pop(context);
                    },
                  ),
                if (authorIsUser)
                  ListTile(
                    leading: Icon(
                      Icons.delete,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      localization.delete,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                    onTap: () {
                      context
                          .read<ChatsBloc>()
                          .add(ChatsDeleteMessage(message.eventId, message.id));
                      Navigator.pop(context);
                    },
                  )
              ],
            ),
          ),
        ));
  }
}
