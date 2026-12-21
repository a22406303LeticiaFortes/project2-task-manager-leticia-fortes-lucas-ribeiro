// ============================================================================
// services/notification_service.dart — FUNCIONALIDADE NATIVA: NOTIFICAÇÕES
// Notificações LOCAIS com o flutter_local_notifications:
//   - lembretes AGENDADOS para a hora escolhida em cada tarefa
//   - notificação imediata (ex.: para testar)
// O package timezone serve para agendar na hora certa de Portugal.
// ============================================================================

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
}
