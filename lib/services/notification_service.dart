// ============================================================================
// services/notification_service.dart — FUNCIONALIDADE NATIVA: NOTIFICAÇÕES
// Notificações LOCAIS com o flutter_local_notifications:
//   - lembretes AGENDADOS para a hora escolhida em cada tarefa
//   - notificação imediata (ex.: para testar)
// E PUSH com o Firebase Cloud Messaging (firebase_messaging):
//   - token do dispositivo (guardado em users/{uid}) para receber push
//   - mensagens recebidas com a app aberta são mostradas como notificação
// O package timezone serve para agendar na hora certa de Portugal.
// ============================================================================

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/task_model.dart';
import '../utils/constants.dart';

class NotificationService {
  // Singleton: há só UMA instância em toda a app (o plugin só deve ser
  // inicializado uma vez, no main.dart)
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  // Canal Android onde aparecem os lembretes (vê-se nas definições da app)
  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'task_reminders',
      'Task reminders',
      channelDescription: 'Reminders for your tasks',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  // Chamado UMA vez no main.dart, antes de runApp
  Future<void> init() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(AppConstants.timeZone));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
  }

  // No Android 13+ o utilizador tem de autorizar as notificações
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
    >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  // Cada tarefa tem sempre o MESMO id de notificação (a partir da data de
  // criação, que nunca muda). Assim conseguimos reagendar ou cancelar.
  int _idFor(Task task) =>
      (task.createdAt.millisecondsSinceEpoch ~/ 1000) & 0x7fffffff;

  // Agenda (ou reagenda) o lembrete de uma tarefa.
  // Se a tarefa não tem lembrete, já passou ou está concluída, cancela.
  Future<void> scheduleTaskReminder(Task task) async {
    await cancelTaskReminder(task);
    final when = task.reminderAt;
    if (when == null || task.isCompleted || when.isBefore(DateTime.now())) {
      return;
    }
    await _plugin.zonedSchedule(
      id: _idFor(task),
      title: 'Task reminder',
      body: task.title,
      scheduledDate: tz.TZDateTime.from(when, tz.local),
      notificationDetails: _details,
      // "inexact" não precisa da permissão de alarmes exatos
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelTaskReminder(Task task) =>
      _plugin.cancel(id: _idFor(task));

  // Cancela todos os lembretes (ex.: ao fazer Sign Out)
  Future<void> cancelAll() => _plugin.cancelAll();

  // Mostra uma notificação imediatamente
  Future<void> showNow(String title, String body) {
    final id = DateTime.now().millisecondsSinceEpoch ~/ 1000 & 0x7fffffff;
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  // ---------- PUSH (Firebase Cloud Messaging) ----------
  // Chamado UMA vez no main.dart, depois do init().
  // Com a app FECHADA ou em segundo plano, o próprio Android mostra a push.
  // Com a app ABERTA, o Android não mostra nada: somos nós que a mostramos
  // com uma notificação local.
  Future<void> initMessaging() async {
    await FirebaseMessaging.instance.requestPermission();
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        showNow(notification.title ?? 'Task Manager', notification.body ?? '');
      }
    });
  }

  // Token que identifica ESTE dispositivo no FCM.
  // Aparece na consola (Run) para testar no Firebase Console.
  Future<String?> getToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      debugPrint('FCM token: $token');
      return token;
    } catch (_) {
      return null; // ex.: sem internet
    }
  }
}
