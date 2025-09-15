import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:linkify/linkify.dart';

RegExp buildRegexFromNames(List<String> userNames) {
  final pattern = userNames.map(RegExp.escape).join('|');
  return RegExp(
    r'^(.*?)@(' + pattern + r')(?![\w.!@])',
    caseSensitive: true,
    dotAll: true,
  );
}

class MyUserTagLinkifier extends Linkifier {
  const MyUserTagLinkifier({required this.userNamesRegex});
  final RegExp userNamesRegex;

  @override
  List<LinkifyElement> parse(elements, options) {
    final list = <LinkifyElement>[];

    for (var element in elements) {
      if (element is TextElement) {
        var match = userNamesRegex.firstMatch(element.text);

        if (match == null) {
          list.add(element);
        } else {
          var textElement = '';
          var text = element.text.replaceFirst(match.group(0)!, '');
          while (match?.group(1)?.contains(RegExp(r'[\w@]$')) == true) {
            textElement += match!.group(0)!;
            match = userNamesRegex.firstMatch(text);
            if (match == null) {
              textElement += text;
              text = '';
            } else {
              text = text.replaceFirst(match.group(0)!, '');
            }
          }

          if (textElement.isNotEmpty || match?.group(1)?.isNotEmpty == true) {
            list.add(TextElement(textElement + (match?.group(1) ?? '')));
          }

          if (match?.group(2)?.isNotEmpty == true) {
            list.add(UserTagElement('@${match!.group(2)!}'));
          }

          if (text.isNotEmpty) {
            list.addAll(parse([TextElement(text)], options));
          }
        }
      } else {
        list.add(element);
      }
    }

    return list;
  }
}

class UserTagLinkifierHolder extends InheritedWidget {
  UserTagLinkifierHolder(
      {super.key,
      required super.child,
      List<String>? names,
      MyUserTagLinkifier? linkifier})
      : assert(names != null || linkifier != null),
        linkifier = linkifier ??
            MyUserTagLinkifier(userNamesRegex: buildRegexFromNames(names!));

  final MyUserTagLinkifier linkifier;

  static UserTagLinkifierHolder? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<UserTagLinkifierHolder>();
  }

  static UserTagLinkifierHolder of(BuildContext context) {
    final UserTagLinkifierHolder? result = maybeOf(context);
    assert(result != null, 'No UserTagLinkifierHolder found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(UserTagLinkifierHolder oldWidget) =>
      linkifier != oldWidget.linkifier;
}

/// Custom version of Linkify from flutter_linkify, to allow for different
/// styling depending on the linkifier.
class CustomLinkify extends StatelessWidget {
  final String text;

  /// Linkifiers to be used for linkify
  final List<Linkifier> linkifiers;

  /// Callback for tapping a link
  final LinkCallback? onOpen;

  /// linkify's options.
  final LinkifyOptions options;

  // TextSpan

  /// Style for non-link text
  final TextStyle? style;

  /// Style of link text
  final TextStyle? linkStyle;

  /// Style of tag text
  final TextStyle? tagStyle;

  // Text.rich

  /// How the text should be aligned horizontally.
  final TextAlign textAlign;

  /// Text direction of the text
  final TextDirection? textDirection;

  /// The maximum number of lines for the text to span, wrapping if necessary
  final int? maxLines;

  /// How visual overflow should be handled.
  final TextOverflow? overflow;

  /// The number of font pixels for each logical pixel
  final double textScaleFactor;

  /// Whether the text should break at soft line breaks.
  final bool softWrap;

  /// The strut style used for the vertical layout
  final StrutStyle? strutStyle;

  /// Used to select a font when the same Unicode character can
  /// be rendered differently, depending on the locale
  final Locale? locale;

  /// Defines how to measure the width of the rendered text.
  final TextWidthBasis textWidthBasis;

  /// Defines how the paragraph will apply TextStyle.height to the ascent of the first line and descent of the last line.
  final TextHeightBehavior? textHeightBehavior;

  final bool useMouseRegion;

  const CustomLinkify({
    super.key,
    required this.text,
    this.linkifiers = defaultLinkifiers,
    this.onOpen,
    this.options = const LinkifyOptions(),
    // TextSpan
    this.style,
    this.linkStyle,
    this.tagStyle,
    // RichText
    this.textAlign = TextAlign.start,
    this.textDirection,
    this.maxLines,
    this.overflow = TextOverflow.clip,
    this.textScaleFactor = 1.0,
    this.softWrap = true,
    this.strutStyle,
    this.locale,
    this.textWidthBasis = TextWidthBasis.parent,
    this.textHeightBehavior,
    this.useMouseRegion = true,
  });

  @override
  Widget build(BuildContext context) {
    final elements = linkify(
      text,
      options: options,
      linkifiers: linkifiers,
    );

    return Text.rich(
      buildTextSpan(elements,
          style: style ?? Theme.of(context).textTheme.bodyMedium,
          onOpen: onOpen,
          useMouseRegion: useMouseRegion,
          linkStyle: (style ?? Theme.of(context).textTheme.bodyMedium)
              ?.copyWith(
                color: Colors.blueAccent,
                decoration: TextDecoration.underline,
              )
              .merge(linkStyle),
          tagStyle: (style ?? Theme.of(context).textTheme.bodyMedium)
              ?.copyWith(fontWeight: FontWeight.bold)
              .merge(tagStyle)),
      textAlign: textAlign,
      textDirection: textDirection,
      maxLines: maxLines,
      overflow: overflow,
      textScaler: TextScaler.linear(textScaleFactor),
      softWrap: softWrap,
      strutStyle: strutStyle,
      locale: locale,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }
}

/// Adapted from original flutter_linkify code to add tagStyle
TextSpan buildTextSpan(
  List<LinkifyElement> elements, {
  TextStyle? style,
  TextStyle? linkStyle,
  TextStyle? tagStyle,
  LinkCallback? onOpen,
  bool useMouseRegion = false,
}) =>
    TextSpan(
      children: buildTextSpanChildren(
        elements,
        style: style,
        linkStyle: linkStyle,
        tagStyle: tagStyle,
        onOpen: onOpen,
        useMouseRegion: useMouseRegion,
      ),
    );

/// Adapted from original flutter_linkify code to add tagStyle
List<InlineSpan>? buildTextSpanChildren(
  List<LinkifyElement> elements, {
  TextStyle? style,
  TextStyle? linkStyle,
  TextStyle? tagStyle,
  LinkCallback? onOpen,
  bool useMouseRegion = false,
}) =>
    [
      for (var element in elements)
        if (element is LinkableElement)
          TextSpan(
            text: element.text,
            style: element is UserTagElement ? tagStyle : linkStyle,
            recognizer: onOpen != null
                ? (TapGestureRecognizer()..onTap = () => onOpen(element))
                : null,
            mouseCursor: useMouseRegion ? SystemMouseCursors.click : null,
          )
        else
          TextSpan(
            text: element.text,
            style: style,
          ),
    ];
