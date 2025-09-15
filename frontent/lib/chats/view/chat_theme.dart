import 'package:flutter/material.dart';

class ChatTheme extends InheritedWidget {
  ChatTheme(
      {super.key,
      required this.theme,
      required super.child,
      Color? authorBoxColor,
      Color? authorTextColor,
      Color? authorLinkColor,
      Color? replyIntroTextColor})
      : authorBoxColor = authorBoxColor ??
            (theme.colorScheme.brightness == Brightness.dark
                ? theme.colorScheme.secondaryContainer
                : theme.colorScheme.secondary),
        authorTextColor = authorTextColor ??
            (theme.colorScheme.brightness == Brightness.dark
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSecondary),
        authorLinkColor = authorLinkColor ??
            (theme.colorScheme.brightness == Brightness.dark
                ? theme.colorScheme.onSecondaryContainer
                : theme.colorScheme.onSecondary),
        boxColor = theme.colorScheme.brightness == Brightness.dark
            ? theme.colorScheme.primaryContainer
            : const Color.fromARGB(255, 233, 233, 233),
        textColor = theme.colorScheme.onSurface,
        linkColor = theme.colorScheme.primary,
        replyIntroTextColor = theme.colorScheme.onSurface.withOpacity(0.7),
        replyTextColor = theme.colorScheme.onSurface.withOpacity(0.7);

  final ThemeData theme;

  // messages from current user
  final Color authorBoxColor;
  final Color authorTextColor;
  final Color authorLinkColor;
  final double authorFontSize = 12.0;

  // messages from other users
  final Color boxColor;
  final Color textColor;
  final Color linkColor;
  final double fontSize = 16;

  // replies
  final int overlapReply = 8;
  final Color replyIntroTextColor;
  final Color replyTextColor;
  final double repliedMessageFontSize = 12;
  final double repliedMessageInfoFontSize = 12;
  final int maxLineInReply = 4;
  final double opacityReplyImage = 0.6;

  // image messages
  final double imageWidthRatio = 0.7;
  final double imageHeightRatio = 0.4;
  final double imageWidthRatioReply = 0.4;
  final double imageHeightRatioReply = 0.3;

  // time info messages
  final double timeInfoFontsize = 12.0;
  final Color timeInfoColor = Colors.grey;
  final double timeInfoFontSize = 14;

  // deleted messages
  final double fontDeletedMessage = 12.0;
  final Color colorDeletedMessage = Colors.grey;

  // paddings
  final EdgeInsets paddingChatBlock = const EdgeInsets.only(top: 16);
  final EdgeInsets paddingAvatar = const EdgeInsets.only(right: 5);
  final double avatarRadius = 16;

  final double textPaddingValue = 8;
  final double textMarginValue = 4;
  final double textHeight = 1.2;

  // emoji messages
  final double emojiMessageFontSize = 30;

  // reactions
  final double bottomPaddingIfReactions = 24;
  final double reactionFontSize = 14;

  static ChatTheme? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ChatTheme>();
  }

  static ChatTheme of(BuildContext context) {
    final ChatTheme? result = maybeOf(context);
    assert(result != null, 'No ChatTheme found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(ChatTheme oldWidget) => theme != oldWidget.theme;
}
