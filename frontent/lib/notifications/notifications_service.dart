import 'dart:developer';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:awesome_notifications_fcm/awesome_notifications_fcm.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:go_router/go_router.dart';
import 'package:overlay_support/overlay_support.dart';

import 'package:app/auth/auth.dart';
import 'package:app/events/events.dart';
import 'package:app/main.dart';
import 'package:app/utils.dart';

import 'notification_enum.dart';
import 'notifications_utils.dart';
import 'overlay_notification.dart';

class NotificationsService {
  static ReceivePort? receivePort;

  static void initialize({required bool debug}) {
    initializeLocalNotifications(debug: debug);
    initializeRemoteNotifications(debug: debug);
    initializeIsolateReceivePort();
  }

  /// Modifies the initial route depending on whether the user opened the app
  /// from a terminated state by clicking on a notification.
  /// If he did, set the initial route to the corresponding screen.
  static Future<String?> setRouteFromInitialNotification(
      [Duration maxWaitingTime = const Duration(seconds: 2)]) async {
    String initialRoute = '/';

    final initialAction = await AwesomeNotifications()
        .getInitialNotificationAction(removeFromActionEvents: true)
        .timeout(maxWaitingTime, onTimeout: () => null);

    if (initialAction != null && initialAction.payload != null) {
      final data = parseNotificationPayload(initialAction.payload!);
      NotificationAction? action = getAction(data['action']!);
      if (action == NotificationAction.specialMessage) {
        initialRoute = '/special-chat';
      } else if (action != null) {
        int? eventId = data['event_id'];
        if (eventId != null) {
          initialRoute = '/event/$eventId?tab=${action.tabIndex}';
        }
      }
    }
    return initialRoute;
  }

  static void setListeners() {
    AwesomeNotifications().setListeners(
        onActionReceivedMethod: onActionReceivedMethod,
        onNotificationCreatedMethod: onNotificationCreatedMethod,
        onNotificationDisplayedMethod: onNotificationDisplayedMethod,
        onDismissActionReceivedMethod: onDismissActionReceivedMethod);
  }

  static Future<bool> requestPermission() {
    return AwesomeNotifications().requestPermissionToSendNotifications();
  }

  static Future<bool> isNotificationAllowed() {
    return AwesomeNotifications().isNotificationAllowed();
  }

  /// Use this method to detect when a new notification or a schedule is created
  ///
  /// WARNING: if we add new kinds of notifications (reminders, marketing...),
  /// this should be modified accordingly
  @pragma("vm:entry-point")
  static Future<void> onNotificationCreatedMethod(
      ReceivedNotification receivedNotification) async {
    if (receivedNotification.createdLifeCycle ==
        NotificationLifeCycle.Foreground) {
      if (receivedNotification.payload != null) {
        final data = parseNotificationPayload(receivedNotification.payload!);
        final record = ingestNotificationData(data);

        if (record != null && record.showOverlay) {
          if (record.eventId != null &&
              receivedNotification.title != null &&
              receivedNotification.body != null) {
            showOverlayNotification(
                context: navigatorKey.currentContext,
                (context) => OverlayNotification(
                    eventId: record.eventId!,
                    title: receivedNotification.title!,
                    body: receivedNotification.body!,
                    tabIndex: record.action.tabIndex),
                duration: const Duration(seconds: 2));
          }
        }
      }
    }
  }

  /// Use this method to detect every time that a new notification is displayed
  @pragma("vm:entry-point")
  static Future<void> onNotificationDisplayedMethod(
      ReceivedNotification receivedNotification) async {
    // do nothing for now
  }

  /// Use this method to detect when the user taps on a notification or action button
  @pragma("vm:entry-point")
  static Future<void> onActionReceivedMethod(
      ReceivedAction receivedAction) async {
    final context = navigatorKey.currentContext;
    if (context == null) return; // app is likely terminated

    if (receivedAction.payload != null) {
      final data = parseNotificationPayload(receivedAction.payload!);
      NotificationAction? action = getAction(data['action']!);
      if (action == NotificationAction.specialMessage) {
        context.go('/special-chat');
      } else if (action != null) {
        int? eventId = data['event_id'];
        if (eventId != null) {
          context.read<EventsBloc>().add(SyncEvent(eventId));
          openEvent(context, eventId, initialTabIndex: action.tabIndex);
        }
      }
    }
  }

  /// Use this method to detect if the user dismissed a notification
  /// Waits for app to be running
  @pragma("vm:entry-point")
  static Future<void> onDismissActionReceivedMethod(
      ReceivedAction receivedAction) async {
    // do nothing for now
  }

  /// Use this method to execute on background when a silent data arrives
  /// (even while terminated).
  @pragma('vm:entry-point')
  static Future<void> mySilentDataHandle(FcmSilentData silentData) async {
    if (receivePort == null) {
      log('mySilentDataHandle was called inside a parallel Dart isolate');
      SendPort? sendPort =
          IsolateNameServer.lookupPortByName('silent_action_port');

      if (sendPort != null) {
        log('Redirecting the execution to main isolate process.');
        sendPort.send(silentData.toMap());
        return;
      }
    }

    if (silentData.createdLifeCycle == NotificationLifeCycle.Foreground) {
      if (silentData.data != null) {
        final data = parseNotificationPayload(silentData.data!);
        ingestNotificationData(data);
      }
    }
  }

  // Request FCM token to Firebase
  static Future<String?> getFirebaseMessagingToken() async {
    String? firebaseAppToken;
    if (await AwesomeNotificationsFcm().isFirebaseAvailable) {
      try {
        firebaseAppToken =
            await AwesomeNotificationsFcm().requestFirebaseAppToken();
      } catch (exception) {
        log('$exception', error: exception);
      }
    } else {
      log('Firebase is not available on this project');
    }
    return firebaseAppToken;
  }

  static void showNotification(
      {required String title,
      required String body,
      String channelKey = 'main_channel',
      String? payload}) async {
    final int id = math.Random().nextInt(10 ^ 6);
    AwesomeNotifications().createNotification(
        content: NotificationContent(
            id: id, channelKey: channelKey, title: title, body: body));
  }

  static void dismissNotification(int id) {
    AwesomeNotifications().dismiss(id);
  }

  static void dismissAllNotifications() {
    AwesomeNotifications().dismissAllNotifications();
  }

  static void cancelNotification(int id) {
    AwesomeNotifications().cancel(id);
  }

  static void cancelAllNotifications() {
    AwesomeNotifications().cancelAll();
  }

  static void setBadgeValue(int value) {
    if (value == 0) {
      AwesomeNotifications().resetGlobalBadge();
    } else {
      AwesomeNotifications().setGlobalBadgeCounter(value);
    }
  }

  static Future<void> openSettings() {
    return AwesomeNotifications().showNotificationConfigPage();
  }

  static void initializeLocalNotifications({required bool debug}) async {
    AwesomeNotifications().initialize(
        'resource://drawable/res_icon_colored',
        [
          NotificationChannel(
              channelKey: 'main_channel',
              channelName: 'Main',
              channelDescription: 'Main notification channel',
              channelShowBadge: true,
              importance: NotificationImportance.High,
              defaultColor: const Color(0xFFC65000),
              ledColor: const Color(0xFFC65000))
        ],
        debug: debug);
  }

  static Future<void> initializeRemoteNotifications(
      {required bool debug}) async {
    await Firebase.initializeApp();
    await AwesomeNotificationsFcm().initialize(
        onFcmSilentDataHandle: mySilentDataHandle,
        onFcmTokenHandle: myFcmTokenHandle,
        onNativeTokenHandle: myNativeTokenHandle,
        licenseKeys: [_awesomeNotificationsFcmLicenseKey],
        debug: debug);
  }

  /// Use this method to detect when a new fcm token is received
  @pragma("vm:entry-point")
  static Future<void> myFcmTokenHandle(String token) async {
    debugPrint('FCM Token:"$token"');
    AuthRepository().updateFCMToken(token);
  }

  /// Use this method to detect when a new native token is received
  @pragma("vm:entry-point")
  static Future<void> myNativeTokenHandle(String token) async {
    // Don't think we have to do anything here
    debugPrint('Native Token:"$token"');
  }

  /// Allow to transfer notification processing from a background isolate to the
  /// main isolate. For processing silent data with a valid context.
  static Future<void> initializeIsolateReceivePort() async {
    receivePort = ReceivePort('Silent action port in main isolate')
      ..listen((silentDataMap) =>
          mySilentDataHandle(FcmSilentData().fromMap(silentDataMap)!));

    // This initialization only happens on main isolate
    IsolateNameServer.registerPortWithName(
        receivePort!.sendPort, 'silent_action_port');
  }
}

// hardcoded keys are not great, but this is worth $10 and linked to this app ID
const String _awesomeNotificationsFcmLicenseKey =
    "2024-06-25==SqslXpxp2W1qvreP8pV/4h2EC47rNZoNDFDWPyorgoZrm3NZSwzWG0Syl7OKxENX9rm8w0G+DNZKpzuzOk2b+2UK1V7JleShz2a6QxjvyyDDjRbxhg1CJJrpveZtmsynsn+GhFVjVz9bW0MON6/Kq4AAYNCmH88ieazTzESBqeZ74EdosH92oEzqM2EydYwzqW9qqbaO4q66uxs0BZjXmOc2WLjyE2t+m4QN7YqCWogl5AMGKnI4ZwH8eNDHw68bFZsnLgClcqJcpPUF1hsDDh0e2ORzNQQRTH/V6WxrmBN89ApPx/J9YIPM1f5/tPddQ1n5CoPlKSh9c8qryohAEg==";
