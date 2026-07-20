import 'package:flutter/widgets.dart';
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../database/database_helper.dart';

class NotificationService {
  NotificationService._internal();
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    // Timezone init
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation(_safeTimeZone()));

    // Initialization settings
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      InitializationSettings(android: androidInit, iOS: iosInit),
    );

    // Android channel (id must match when scheduling)
    const channel = AndroidNotificationChannel(
      'exp_reminders',
      'Expiration Reminders',
      description: 'Reminds you 3 days before expiration',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Android 13+ (API 33) requires runtime notification permission
    if (Platform.isAndroid) {
      // Prefer plugin API (more direct / avoids OEM quirks with generic permission handlers)
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }

    _initialized = true;
  }

  // Schedules reminder at 09:00 local time, 3 days before expiration
  Future<void> scheduleReminderForItem({
    required String itemUuid,
    required DateTime expirationDate,
    String? itemName,
  }) async {
    if (!_initialized) await init();

    final reminderLocal = DateTime(
      expirationDate.year,
      expirationDate.month,
      expirationDate.day,
      9,
      0,
    ).subtract(const Duration(days: 3));

    final tzTime = tz.TZDateTime.from(reminderLocal, tz.local);
    final id = _idFromUuid(itemUuid);

    // Localized title and body via DB translations
    final locale = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final title = await _getTranslationByName(
      'trn_notificationTitle',
      locale,
      fallback: 'Expiration reminder',
    );
    // Resolve localized item name from DB (fallback to provided or generic)
    final localizedItemName = await _getLocalizedItemName(itemUuid, locale) ?? itemName ?? _defaultItemName(locale);
    final bodyTemplate = await _getTranslationByName(
      'trn_notificationBody',
      locale,
      fallback: "'{item}' expires soon (on {date})",
    );
    // Ensure display date uses date-only to avoid TZ off-by-one
    final displayDate = DateTime(expirationDate.year, expirationDate.month, expirationDate.day);
    final dateStr = _formatDateForLocale(displayDate, locale);
    final body = bodyTemplate
        .replaceFirst('{item}', localizedItemName)
        .replaceFirst('{date}', dateStr);

    // If target time already passed (day <= -3), show now instead of skipping
    if (reminderLocal.isBefore(DateTime.now())) {
      await _plugin.show(
        id,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'exp_reminders',
            'Expiration Reminders',
            channelDescription: 'Reminds you 3 days before expiration',
            priority: Priority.high,
            importance: Importance.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
      return;
    }

    final details = const NotificationDetails(
      android: AndroidNotificationDetails(
        'exp_reminders',
        'Expiration Reminders',
        channelDescription: 'Reminds you 3 days before expiration',
        priority: Priority.high,
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    // On Android 12+ exact alarms may be blocked unless the user enables “Alarms & reminders”.
    // Try exact first; fall back to inexact so notifications still work.
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzTime,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzTime,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
      );
    }
  }

  // Schedules multiple reminders at offsets [3,2,1,0] days before expiration (09:00 local)
  Future<void> scheduleAllRemindersForItem({
    required String itemUuid,
    required DateTime expirationDate,
    String? itemName,
  }) async {
    if (!_initialized) await init();

    // Only future notifications
    final now = DateTime.now();
    for (final offset in const [3, 2, 1, 0]) {
      final anchor = DateTime(
        expirationDate.year,
        expirationDate.month,
        expirationDate.day,
        9,
        0,
      );
      final fireLocal = anchor.subtract(Duration(days: offset));
      if (!fireLocal.isAfter(now)) continue; // skip past

      final tzTime = tz.TZDateTime.from(fireLocal, tz.local);
      final id = _idFromUuidWithOffset(itemUuid, offset);

      final locale = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      final title = await _getTranslationByName(
        'trn_notificationTitle',
        locale,
        fallback: 'Expiration reminder',
      );

      // Prefer relative text; fallback to absolute date
      final localizedItemName = await _getLocalizedItemName(itemUuid, locale) ?? itemName ?? _defaultItemName(locale);
      final body = await _buildRelativeBody(locale, localizedItemName, expirationDate, offset);

      final details = const NotificationDetails(
        android: AndroidNotificationDetails(
          'exp_reminders',
          'Expiration Reminders',
          channelDescription: 'Reminds you 3 days before expiration',
          priority: Priority.high,
          importance: Importance.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzTime,
          details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null,
        );
      } catch (_) {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzTime,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null,
        );
      }
    }
  }

  Future<void> cancelReminderForItem(String itemUuid) async {
    if (!_initialized) await init();
    await _plugin.cancel(_idFromUuid(itemUuid));
  }

  Future<void> cancelAllRemindersForItem(String itemUuid) async {
    if (!_initialized) await init();
    for (final offset in const [3, 2, 1, 0]) {
      await _plugin.cancel(_idFromUuidWithOffset(itemUuid, offset));
    }
  }

  Future<void> rescheduleAllFromDatabase() async {
    if (!_initialized) await init();
    final db = await DatabaseHelper().database;
    final items = await db.rawQuery(
      '''
      SELECT uuid, name, exp_date
      FROM items
      WHERE deleted_at IS NULL AND exp_date IS NOT NULL
      ''',
    );

    for (final row in items) {
      try {
        final uuid = row['uuid'] as String;
        final name = row['name'] as String?;
        final expStr = row['exp_date'] as String?;
        if (expStr == null) continue;
        final exp = DateTime.tryParse(expStr);
        if (exp == null) continue;
        await scheduleAllRemindersForItem(itemUuid: uuid, expirationDate: exp, itemName: name);
      } catch (_) {
        // Skip invalid rows gracefully
      }
    }
  }

  // Helpers
  int _idFromUuid(String uuid) => uuid.hashCode & 0x7fffffff;
  int _idFromUuidWithOffset(String uuid, int offsetDays) {
    final base = _idFromUuid(uuid) & 0x1fffffff; // keep headroom
    return (base << 2) | (offsetDays & 0x3); // embed 2-bit offset
  }

  Future<String> _getTranslationByName(String name, String locale, {required String fallback}) async {
    try {
      final db = await DatabaseHelper().database;
      final rows = await db.query(
        'translations',
        columns: [locale],
        where: 'name = ? AND ui = 1',
        whereArgs: [name],
        limit: 1,
      );
      if (rows.isEmpty) return fallback;
      final value = rows.first[locale] as String?;
      return value == null || value.isEmpty ? fallback : value;
    } catch (_) {
      return fallback;
    }
  }

  String _formatDateForLocale(DateTime date, String locale) {
    // Simple readable format per locale without intl dependency here
    switch (locale) {
      case 'de':
        return _two(date.day) + '.' + _two(date.month) + '.' + date.year.toString();
      default:
        return date.year.toString() + '-' + _two(date.month) + '-' + _two(date.day);
    }
  }

  Future<String> _buildRelativeBody(
    String locale,
    String itemName,
    DateTime expirationDate,
    int offsetDays,
  ) async {
    if (offsetDays == 0) {
      final todayTpl = await _getTranslationByName(
        'trn_notificationToday',
        locale,
        fallback: "'{item}' expires today",
      );
      return todayTpl.replaceFirst('{item}', itemName);
    }

    final inDaysTpl = await _getTranslationByName(
      'trn_notificationInDays',
      locale,
      fallback: "'{item}' expires in {days} days",
    );
    final body = inDaysTpl
        .replaceFirst('{item}', itemName)
        .replaceFirst('{days}', offsetDays.toString());
    return body;
  }

  Future<String?> _getLocalizedItemName(String itemUuid, String locale) async {
    try {
      final db = await DatabaseHelper().database;
      final rows = await db.rawQuery(
        '''
        SELECT COALESCE(t."$locale", i.name) AS title
        FROM items i
        LEFT JOIN translations t ON i.trn_id = t.uuid
        WHERE i.uuid = ?
        LIMIT 1
        ''',
        [itemUuid],
      );
      if (rows.isEmpty) return null;
      final value = rows.first['title'] as String?;
      return value;
    } catch (_) {
      return null;
    }
  }

  String _defaultItemName(String locale) {
    switch (locale) {
      case 'de':
        return 'Artikel';
      case 'fr':
        return 'Article';
      case 'it':
        return 'Articolo';
      case 'es':
        return 'Artículo';
      default:
        return 'Item';
    }
  }

  String _two(int n) => n < 10 ? '0' + n.toString() : n.toString();

  String _safeTimeZone() {
    try {
      return tz.local.name; // Already set by host if available
    } catch (_) {
      return 'UTC';
    }
  }
}


