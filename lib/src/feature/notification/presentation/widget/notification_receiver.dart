import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_starter/src/core/notification/notification_service.dart';
import 'package:flutter_starter/src/core/utils/logger.dart';

/// {@template notification_receiver}
/// Обработчик уведомлений
/// {@endtemplate}
class NotificationReceiver extends StatefulWidget {
  /// {@macro notification_receiver}
  const NotificationReceiver({required this.child, super.key});

  final Widget child;

  static Future<void> requestPermissions() async {
    await Future<void>.delayed(const Duration(seconds: 3));
    if (Platform.isIOS) {
      await NotificationService.flutterLocalNotificationsPlugin
          ?.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } else if (Platform.isAndroid) {
      final androidImplementation = NotificationService
          .flutterLocalNotificationsPlugin
          ?.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidImplementation?.requestNotificationsPermission();
    }
  }

  @override
  State<NotificationReceiver> createState() => _NotificationReceiverState();
}

class _NotificationReceiverState extends State<NotificationReceiver>
    with WidgetsBindingObserver {
  /// Подписки на потоки уведомлений; отменяются в [dispose]
  final List<StreamSubscription<Object?>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    unawaited(_isAndroidPermissionGranted());
    unawaited(NotificationReceiver.requestPermissions());
    _configureSelectNotificationSubject();
    unawaited(NotificationService.cancelAllNotifications());
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(NotificationService.cancelAllNotifications());
    }
  }

  Future<void> _isAndroidPermissionGranted() async {
    if (Platform.isAndroid) {
      await NotificationService.flutterLocalNotificationsPlugin
          ?.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
    }
  }

  void _configureSelectNotificationSubject() {
    _subscriptions.addAll([
      NotificationService.selectNotificationStream.stream.listen((data) {}),
      FirebaseMessaging.onMessage.listen(_showNotification),
      FirebaseMessaging.onMessageOpenedApp.listen(_selectNotification),
    ]);

    unawaited(
      FirebaseMessaging.instance.getInitialMessage().then(_selectNotification),
    );
  }

  void _showNotification(RemoteMessage message) {
    mainTalker.info(jsonEncode(message.toMap()));
    unawaited(NotificationService.showFlutterNotification(message));
  }

  void _selectNotification(RemoteMessage? message) {
    final data = message?.data;

    if (data != null) {
      _showNotification(message!);

      NotificationService.selectNotificationStream.add(data);
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    NotificationService.close();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
