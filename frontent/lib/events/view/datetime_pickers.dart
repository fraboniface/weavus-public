import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:intl/intl.dart';

import 'package:app/events/events.dart';

const int allowedYearsInPastOrFuture = 5;
const int daysInYear = 365; // approximative but ok
const allowedTimeInPastOrFuture =
    Duration(days: allowedYearsInPastOrFuture * daysInYear);

class EventDatesInputWidget extends StatelessWidget {
  const EventDatesInputWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return BlocBuilder<EventEditCubit, EventEditState>(
      builder: (context, state) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
              title: Text(loc.allDay),
              value: state.allDay,
              onChanged: (v) => context.read<EventEditCubit>().setAllDay(v)),
          state.allDay
              ? TextButton.icon(
                  label: Text(loc.chooseTheDates),
                  icon: const Icon(Icons.date_range),
                  onPressed: () async {
                    final cubit = context.read<EventEditCubit>();
                    final now = DateTime.now();
                    final dates = await showDateRangePicker(
                        context: context,
                        initialDateRange: state.start == null
                            ? null
                            : DateTimeRange(
                                start: state.start!,
                                end: state.end ?? state.start!),
                        firstDate: now.subtract(allowedTimeInPastOrFuture),
                        lastDate: now.add(allowedTimeInPastOrFuture));
                    if (dates != null) {
                      cubit.setDateRange(dates);
                    }
                  },
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    DateTimeInputWidget(start: true),
                    Icon(Icons.arrow_forward),
                    DateTimeInputWidget(start: false),
                  ],
                ),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: state.datesInvalid
                  ? Text(
                      loc.endBeforeStart,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge!
                          .copyWith(color: theme.colorScheme.error),
                    )
                  : Text(
                      getEventDatesString(
                          context: context,
                          start: state.start,
                          end: state.end,
                          allDay: state.allDay,
                          inEdit: true),
                      textAlign: TextAlign.center,
                    )),
        ],
      ),
    );
  }
}

class DateTimeInputWidget extends StatelessWidget {
  const DateTimeInputWidget({super.key, required this.start});
  final bool start;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final cubit = context.read<EventEditCubit>();
    return BlocBuilder<EventEditCubit, EventEditState>(
      bloc: cubit,
      buildWhen: (previous, current) =>
          current.start != previous.start || current.end != previous.end,
      builder: (context, state) {
        final now = DateTime.now();

        final timeFormat = DateFormat.Hm(locale);
        var dateFormat = DateFormat.MMMEd(locale);
        if ((state.start?.year ?? now.year) != now.year ||
            (state.end?.year ?? now.year) != now.year) {
          dateFormat = DateFormat.yMMMEd(locale);
        }
        final unconstrainedFirstDate = now.subtract(allowedTimeInPastOrFuture);
        final unconstrainedLastDate = now.add(allowedTimeInPastOrFuture);
        late final DateTime firstDate;
        late final DateTime lastDate;
        late final String dateText;
        late final String timeText;
        if (start) {
          firstDate = unconstrainedFirstDate;
          lastDate = state.end ?? unconstrainedLastDate;
          dateText = state.start != null
              ? dateFormat.format(state.start!)
              : localization.startDate;
          timeText = state.start != null
              ? timeFormat.format(state.start!)
              : localization.startTime;
        } else {
          firstDate = state.start ?? unconstrainedFirstDate;
          lastDate = unconstrainedLastDate;
          dateText = state.end != null || state.start != null
              ? dateFormat.format(state.end ?? state.start!)
              : localization.endDate;
          timeText = state.end != null
              ? timeFormat.format(state.end!)
              : state.start != null
                  ? localization.endTimeUndefined
                  : localization.endTime;
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
                onPressed: !start && state.start == null
                    ? null
                    : () async {
                        final DateTime? date = await showDatePicker(
                            context: context,
                            firstDate: firstDate,
                            initialDate: start ? state.start : state.end,
                            lastDate: lastDate,
                            cancelText: localization.delete);
                        cubit.setDate(date, start: start);
                      },
                child: Text(dateText)),
            TextButton(
                onPressed: state.start == null
                    ? null
                    : () async {
                        TimeOfDay? time = await showDialog(
                            context: context,
                            builder: (context) => WheelTimePicker(
                                start: start,
                                initialTime: start && state.start != null
                                    ? TimeOfDay.fromDateTime(state.start!)
                                    : state.end != null
                                        ? TimeOfDay.fromDateTime(state.end!)
                                        : null));
                        if (time != null) {
                          cubit.setTime(time, start: start);
                        }
                      },
                child: Text(timeText))
          ],
        );
      },
    );
  }
}

class WheelTimePicker extends StatefulWidget {
  const WheelTimePicker(
      {super.key, required this.initialTime, required this.start});
  final bool start;
  final TimeOfDay? initialTime;

  @override
  State<WheelTimePicker> createState() => _WheelTimePickerState();
}

class _WheelTimePickerState extends State<WheelTimePicker> {
  final _hours = List<int>.generate(TimeOfDay.hoursPerDay, (i) => i);
  final _minutes = List<int>.generate(12, (i) => i * 5);
  late TimeOfDay _time;
  late FixedExtentScrollController _hourController;

  @override
  void initState() {
    super.initState();
    _time = widget.initialTime ?? const TimeOfDay(hour: 17, minute: 0);
    _hourController =
        FixedExtentScrollController(initialItem: _hours.indexOf(_time.hour));
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final textStyle = Theme.of(context).textTheme.headlineLarge!;
    final double itemSize = textStyle.fontSize! * 1.5;
    return AlertDialog(
      titleTextStyle: Theme.of(context).textTheme.titleSmall,
      title: Text(localization.pickATime),
      content: SizedBox(
          height: 3 * itemSize,
          width: 5 * itemSize,
          child: Row(
            children: [
              Expanded(
                  child: ListWheelPicker(
                      itemExtent: itemSize,
                      controller: _hourController,
                      children: _hours
                          .map((h) => Text(printInt(h), style: textStyle))
                          .toList(),
                      onChanged: (index) {
                        setState(() {
                          _time = _time.replacing(hour: _hours[index]);
                        });
                      })),
              Text(':', style: textStyle),
              Expanded(
                  child: ListWheelPicker(
                itemExtent: itemSize,
                children: _minutes
                    .map((m) => Text(printInt(m), style: textStyle))
                    .toList(),
                onChanged: (index) {
                  setState(() {
                    _time = _time.replacing(minute: _minutes[index]);
                  });
                },
              ))
            ],
          )),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: Text(localization.cancel)),
        TextButton(
            onPressed: () => Navigator.pop(context, _time),
            child: Text(localization.confirm)),
      ],
    );
  }

  String printInt(int i) => (i < 10 ? '0' : '') + i.toString();
}

class ListWheelPicker extends StatelessWidget {
  const ListWheelPicker(
      {super.key,
      required this.itemExtent,
      required this.children,
      this.onChanged,
      this.controller});
  final double itemExtent;
  final List<Widget> children;
  final void Function(int index)? onChanged;
  final FixedExtentScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return ListWheelScrollView.useDelegate(
      useMagnifier: true,
      magnification: 1.2,
      itemExtent: itemExtent,
      diameterRatio: 10,
      overAndUnderCenterOpacity: 0.5,
      controller: controller,
      physics: const FixedExtentScrollPhysics(),
      childDelegate: ListWheelChildLoopingListDelegate(children: children),
      onSelectedItemChanged: onChanged,
    );
  }
}
