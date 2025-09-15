import 'package:flutter/material.dart';

/// Widget to use when you want to add an initState or dispose method to a
/// StatelessWidget without making it Stateful.
class StatefulWrapper extends StatefulWidget {
  const StatefulWrapper(
      {super.key, required this.child, this.onInit, this.onDispose});
  final Widget child;
  final Function? onInit;
  final Function? onDispose;

  @override
  State<StatefulWrapper> createState() => _StatefulWrapperState();
}

class _StatefulWrapperState extends State<StatefulWrapper> {
  @override
  void initState() {
    super.initState();
    if (widget.onInit != null) {
      widget.onInit!();
    }
  }

  @override
  void dispose() {
    if (widget.onDispose != null) {
      widget.onDispose!();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class ColorSwap extends StatelessWidget {
  const ColorSwap({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Theme(
        data: theme.copyWith(
            colorScheme: colors.copyWith(
                primary: colors.secondary,
                onPrimary: colors.onSecondary,
                secondary: colors.primary,
                surfaceTint: colors.secondary),
            textSelectionTheme:
                TextSelectionThemeData(cursorColor: colors.secondary)),
        child: child);
  }
}

/// Utility class for nullableCopyWith
class Wrapped<T> {
  final T value;
  const Wrapped.value(this.value);
}
