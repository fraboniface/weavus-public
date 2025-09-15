import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class UploadService {
  static void init() {
    FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'upload_service',
          channelName: 'Upload Notification',
          channelDescription:
              'This notification appears when files are being uploaded on your request.',
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: true,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          autoRunOnBoot: false,
          allowWakeLock: true,
          allowWifiLock: true,
        ));

    //FlutterForegroundTask.initCommunicationPort();
  }
}
