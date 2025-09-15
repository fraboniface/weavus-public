import 'dart:developer';

import 'package:device_calendar/device_calendar.dart' as calendars;
import 'package:flutter/material.dart';
import 'package:multiple_result/multiple_result.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:timezone/timezone.dart';

import 'package:app/extensions.dart';
import 'package:app/events/events.dart';

final deviceCalendarPlugin = calendars.DeviceCalendarPlugin();

class CalendarRepository {
  static Future<Result<String, EventStatus>> addEventToCalendar(
      Event event) async {
    if (!event.hasDate) {
      return const Error(EventStatus.errorAddingToCalendar);
    }
    final bool permissionGranted = await _requestPermission();
    if (!permissionGranted) {
      return const Error(EventStatus.calendarPermissionNotGranted);
    }

    final calendar = await _getCalendar();
    if (calendar == null) {
      return const Error(EventStatus.noCalendarFound);
    }

    final calendarEvent =
        _makeCalendarEvent(event: event, calendarId: calendar.id!);

    final createEventResult =
        await deviceCalendarPlugin.createOrUpdateEvent(calendarEvent);

    if (createEventResult?.isSuccess == true) {
      return Success(createEventResult!.data!);
    } else {
      log('Error adding event to device calendar: ${createEventResult?.errors}');
      return const Error(EventStatus.errorAddingToCalendar);
    }
  }

  static Future<bool> updateCalendarEvent(Event event, String calendarEventId,
      [calendars.Calendar? calendar]) async {
    calendar ??= await _getCalendar();
    if (calendar == null) return false;

    if (!event.hasDate) {
      deleteEventFromCalendar(calendarEventId, calendar);
    }

    final calendarEvent = _makeCalendarEvent(
        event: event,
        calendarId: calendar.id!,
        calendarEventId: calendarEventId);

    final updateResult =
        await deviceCalendarPlugin.createOrUpdateEvent(calendarEvent);
    return updateResult?.isSuccess == true;
  }

  static Future<bool> deleteEventFromCalendar(String calendarEventId,
      [calendars.Calendar? calendar]) async {
    calendar ??= await _getCalendar();
    if (calendar == null) return false;
    final deleteResult =
        await deviceCalendarPlugin.deleteEvent(calendar.id, calendarEventId);
    return deleteResult.isSuccess;
  }

  static Future<bool> isInCalendar(
          String calendarEventId, DateTime start, DateTime? end) async =>
      await _retrieveEvent(calendarEventId, start,
          end ?? start.applyTime(const TimeOfDay(hour: 23, minute: 59))) !=
      null;

  // Matches app events to device calendar events
  // Creates a map AppEventId -> CalendarEventId
  // Updates the calendar events (even if not needed, not optimal but I won't
  // spend time on it right now)
  //If a calendar event has no matching app event, it is deleted.
  static Future<Map<int, String>> syncCalendarEvents(
      Iterable<Event> events) async {
    // the next lines attempt to retrieve app events in the device calendar
    // if it fails, returns an empty map
    final accessGranted = await deviceCalendarPlugin.hasPermissions();
    if (!accessGranted.isSuccess || accessGranted.data != true) return {};
    final calendar = await _getCalendar();
    if (calendar == null) return {};
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 100));
    final end = now.add(const Duration(days: 365 * 2));
    final retrieveResult = await deviceCalendarPlugin.retrieveEvents(
        calendar.id!,
        calendars.RetrieveEventsParams(startDate: start, endDate: end));
    if (!retrieveResult.isSuccess || retrieveResult.data == null) return {};
    final calendarEvents = retrieveResult.data!;

    // actual matching
    Map<int, String> idsMap = {};
    bool found;
    for (calendars.Event calendarEvent in calendarEvents) {
      found = false;
      for (Event event in events) {
        if ((calendarEvent.url != null &&
                calendarEvent.url == Uri.tryParse(event.link)) ||
            (calendarEvent.description?.contains(_getUrlString(event.link)) ==
                true)) {
          idsMap[event.id] = calendarEvent.eventId!;
          updateCalendarEvent(event, calendarEvent.eventId!, calendar);
          found = true;
          continue;
        }
      }
      if (!found) {
        deleteEventFromCalendar(calendarEvent.eventId!, calendar);
      }
    }
    return idsMap;
  }

  static Future<calendars.Calendar?> _getCalendar() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final String calendarName = packageInfo.appName;

    calendars.Calendar? calendar = await _getCalendarWithName(calendarName);

    if (calendar == null) {
      final createResult = await deviceCalendarPlugin
          .createCalendar(calendarName, calendarColor: const Color(0xFFC65000));
      if (createResult.isSuccess) {
        calendar = await _getCalendarWithName(calendarName);
      }
    }
    return calendar;
  }

  static Future<calendars.Calendar?> _getCalendarWithName(
      String calendarName) async {
    final calendarListResult = await deviceCalendarPlugin.retrieveCalendars();
    if (calendarListResult.isSuccess &&
        calendarListResult.data?.isNotEmpty == true) {
      return calendarListResult.data!
          .where((calendar) => calendar.name == calendarName)
          .firstOrNull;
    }
    return null;
  }

  static calendars.Event _makeCalendarEvent(
      {required Event event,
      required String calendarId,
      String? calendarEventId}) {
    DateTime start = event.start!;
    DateTime? end = event.end ?? start.add(const Duration(hours: 2));
    if (event.allDay) {
      // The OS or device_calendar modifies the dates when allDay is True
      // resulting in the event showing on the wrong day in the calendar
      // setting the times to midday to have margins with
      // modifications of TZ offset fixes the bug
      start = start.applyTime(const TimeOfDay(hour: 12, minute: 0));
      end = end.applyTime(const TimeOfDay(hour: 12, minute: 30));
    }
    final location = TZDateTime.local(1995).location; // any year works
    String description = _getUrlString(event.link);
    if (event.description?.isNotEmpty ?? false) {
      description = "${event.description}\n\n$description";
    }
    return calendars.Event(calendarId,
        eventId: calendarEventId,
        title: event.title,
        description: description,
        location: event.location,
        start: TZDateTime.from(start, location),
        end: TZDateTime.from(end, location),
        allDay: event.allDay,
        url: Uri.tryParse(event.link),
        status: calendars.EventStatus.Confirmed);
  }

  /// We add "URL: " in front of the link so that users can add links to
  /// other events in the description without breaking [syncCalendarEvents]
  static String _getUrlString(String link) => 'URL: $link';

  static Future<bool> _requestPermission() async {
    final isPermissionGranted = await deviceCalendarPlugin.hasPermissions();

    if (isPermissionGranted.isSuccess && isPermissionGranted.data == true) {
      return true;
    }

    final permissionsGrantedResult =
        await deviceCalendarPlugin.requestPermissions();
    return permissionsGrantedResult.isSuccess &&
        permissionsGrantedResult.data == true;
  }

  static Future<calendars.Event?> _retrieveEvent(
      String calendarEventId, DateTime start, DateTime end) async {
    final calendar = await _getCalendar();
    if (calendar == null) return null;

    const oneDay = Duration(days: 1);
    final startDate = start.subtract(oneDay);
    final endDate = end.add(oneDay);
    final eventsResult = await deviceCalendarPlugin.retrieveEvents(
      calendar.id,
      calendars.RetrieveEventsParams(startDate: startDate, endDate: endDate),
    );
    if (!eventsResult.isSuccess) return null;
    return eventsResult.data!
        .where((event) => event.eventId == calendarEventId)
        .firstOrNull;
  }
}
