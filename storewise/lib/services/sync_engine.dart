import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:sqflite/sqflite.dart';
import '../database/database_helper.dart';
import '../database/db_sync_meta.dart';

class SyncEngine {
  static final SyncEngine _instance = SyncEngine._internal();
  factory SyncEngine() => _instance;
  SyncEngine._internal();

  final _log = Logger('SyncEngine');
  final MethodChannel _channel = const MethodChannel(
    'com.example.storewise/cloudkit',
  );
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final DBSyncMeta _syncMeta = DBSyncMeta();

  Timer? _debounceTimer;
  Timer? _periodicTimer;
  bool _isSyncing = false;
  bool _handlerRegistered = false;
  bool _zoneEmptyAtLastPull = false;
  final Map<String, List<String>> _tableColumnsCache = {};

  int? _lastSyncStartedAt;
  int? _lastSyncFinishedAt;
  String? _lastSyncError;
  int? _lastPullInserted;
  int? _lastPullUpdated;
  int? _lastPullSkipped;
  int? _lastPullDeletions;
  int? _lastPushSaved;
  int? _lastPushDeleted;

  static const List<String> _syncTables = [
    'translations',
    'items',
    'locations',
    'loc_categories',
    'loc_specs',
    'loc_spec_values',
  ];

  bool _isCustomImageFilename(Object? value) {
    return value is String && value.isNotEmpty && !value.startsWith('assets/');
  }

  Future<void> initialize() async {
    try {
      if (!_isIOS() && !_isAndroid()) {
        return;
      }

      final db = await _dbHelper.database;
      await DBSyncMeta.createTable(db);

      String? status;
      try {
        status = await _channel.invokeMethod<String>('ck_init');
      } catch (e) {
        _log.warning('Sync service init failed: $e');
        return;
      }

      if (status == 'available') {
        try {
          await _channel.invokeMethod('ck_subscribe');
        } catch (e) {
          _log.warning('Subscription failed: $e');
        }
        if (_isIOS() && !_handlerRegistered) {
          _channel.setMethodCallHandler((MethodCall call) async {
            if (call.method == 'onCloudKitNotification') {
              debouncedSync();
              return true;
            }
            return false;
          });
          _handlerRegistered = true;
        }
      }
    } catch (e, stackTrace) {
      _log.severe('Initialization failed', e, stackTrace);
    }
  }

  Future<void> sync() async {
    if ((!_isIOS() && !_isAndroid()) || _isSyncing) {
      return;
    }

    _isSyncing = true;
    _lastSyncStartedAt = DateTime.now().millisecondsSinceEpoch;
    _lastSyncError = null;
    try {
      var status = await _channel.invokeMethod<String>('ck_status');
      if (status != 'available') {
        try {
          status = await _channel.invokeMethod<String>('ck_init');
          if (status != 'available') {
            return;
          }
        } catch (e) {
          _log.warning('Failed to initialize sync service: $e');
          return;
        }
      }

      await pull();

      final persistedNeedsBootstrap =
          (await _syncMeta.getValue('needsBootstrap')) == '1';
      if (_zoneEmptyAtLastPull || persistedNeedsBootstrap) {
        try {
          final db = await _dbHelper.database;
          if (await _hasUserData(db)) {
            await _bootstrapSeeds(db);
            _zoneEmptyAtLastPull = false;
            await _syncMeta.setValue('needsBootstrap', '0');
          } else {
            await _syncMeta.setValue('needsBootstrap', '1');
          }
        } catch (e) {
          _log.warning('Bootstrap seeds failed: $e');
        }
      }
      await push();
    } catch (e, stackTrace) {
      _log.severe('Sync failed', e, stackTrace);
      _lastSyncError = e.toString();
    } finally {
      _isSyncing = false;
      _lastSyncFinishedAt = DateTime.now().millisecondsSinceEpoch;
    }
  }

  Future<void> push() async {
    try {
      final db = await _dbHelper.database;
      int totalSaved = 0;
      int totalDeleted = 0;

      for (final table in _syncTables) {
        final pending = await db.query(
          table,
          where: 'sync_status = ? AND deleted_at IS NULL',
          whereArgs: ['pending'],
        );

        if (pending.isNotEmpty) {
          try {
            final savedUUIDs = await _channel.invokeMethod<List<dynamic>>(
              'ck_pushOps',
              {'table': table, 'records': pending},
            );

            if (savedUUIDs != null && savedUUIDs.isNotEmpty) {
              for (final uuid in savedUUIDs) {
                await db.update(
                  table,
                  {'sync_status': 'synced'},
                  where: 'uuid = ?',
                  whereArgs: [uuid],
                );
              }
              totalSaved += savedUUIDs.length;

              // Android Drive: upload referenced custom images as blobs into appDataFolder.
              if (_isAndroid()) {
                final filenames =
                    pending
                        .map((r) => r['image_path'])
                        .where(_isCustomImageFilename)
                        .cast<String>()
                        .toSet()
                        .toList();
                if (filenames.isNotEmpty) {
                  try {
                    await _channel.invokeMethod('ck_syncImagesUpload', {
                      'filenames': filenames,
                    });
                  } catch (e) {
                    _log.warning('Image upload failed (Drive): $e');
                  }
                }
              }
            }
          } catch (e, stackTrace) {
            _log.severe('Failed to push $table: $e', e, stackTrace);
          }
        }

        final pendingDeletions = await db.query(
          table,
          columns: ['uuid'],
          where: 'sync_status = ? AND deleted_at IS NOT NULL',
          whereArgs: ['pending'],
        );

        if (pendingDeletions.isNotEmpty) {
          final deletionUUIDs =
              pendingDeletions.map((r) => r['uuid'] as String).toList();
          try {
            final deletedUUIDs = await _channel.invokeMethod<List<dynamic>>(
              'ck_deleteOps',
              {'table': table, 'uuids': deletionUUIDs},
            );

            if (deletedUUIDs != null && deletedUUIDs.isNotEmpty) {
              for (final uuid in deletedUUIDs) {
                await db.update(
                  table,
                  {'sync_status': 'synced'},
                  where: 'uuid = ?',
                  whereArgs: [uuid],
                );
              }
              totalDeleted += deletedUUIDs.length;
            }
          } catch (e, stackTrace) {
            _log.severe(
              'Failed to push deletions from $table: $e',
              e,
              stackTrace,
            );
          }
        }
      }
      _lastPushSaved = totalSaved;
      _lastPushDeleted = totalDeleted;
    } catch (e, stackTrace) {
      _log.severe('Push failed', e, stackTrace);
      _lastSyncError = e.toString();
    }
  }

  Future<void> pull() async {
    try {
      final status = await _channel.invokeMethod<String>('ck_status');
      if (status != 'available') {
        return;
      }

      final db = await _dbHelper.database;
      final lastToken = await _syncMeta.getValue('serverChangeToken');

      Map<dynamic, dynamic>? response;
      try {
        response = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'ck_fetchDeltas',
          {'sinceToken': lastToken},
        );
      } catch (e) {
        final errorMsg = e.toString().toLowerCase();
        // Android Drive: treat fetch issues as "sync temporarily unavailable" (don't crash startup).
        if (_isAndroid() &&
            (errorMsg.contains('fetch_error') ||
                errorMsg.contains('the name must not be empty'))) {
          _log.warning('Drive fetch deltas failed: $e');
          return;
        }
        if (errorMsg.contains('invalid bundle id') ||
            errorMsg.contains('container not properly configured')) {
          return;
        }
        if (errorMsg.contains('zone was purged') ||
            errorMsg.contains('zone not found') ||
            errorMsg.contains('change token') ||
            errorMsg.contains('token')) {
          await _syncMeta.deleteValue('serverChangeToken');
          try {
            response = await _channel.invokeMethod<Map<dynamic, dynamic>>(
              'ck_fetchDeltas',
              {'sinceToken': null},
            );
          } catch (_) {
            rethrow;
          }
        } else {
          rethrow;
        }
      }

      if (response == null) {
        return;
      }

      final changes = response['changes'] as List<dynamic>? ?? [];
      final deletions = response['deletions'] as List<dynamic>? ?? [];
      final nextToken = response['nextToken'] as String?;

      // Android Drive: token/modifiedTime races can cause "no changes" even when local DB is behind.
      // To keep the UX "just works", periodically do a full refresh (sinceToken=null) when incremental returns nothing.
      if (_isAndroid() &&
          lastToken != null &&
          changes.isEmpty &&
          deletions.isEmpty) {
        final now = DateTime.now().millisecondsSinceEpoch;
        final lastFullPullAtStr = await _syncMeta.getValue(
          'androidLastFullPullAt',
        );
        final lastFullPullAt = int.tryParse(lastFullPullAtStr ?? '') ?? 0;
        const minFullPullIntervalMs =
            2 * 60 * 1000; // at most once per 2 minutes
        if (now - lastFullPullAt > minFullPullIntervalMs) {
          try {
            final full = await _channel.invokeMethod<Map<dynamic, dynamic>>(
              'ck_fetchDeltas',
              {'sinceToken': null},
            );
            if (full != null) {
              response = full;
              await _syncMeta.setValue('androidLastFullPullAt', now.toString());
            }
          } catch (e) {
            _log.warning('Android full refresh pull failed: $e');
          }
        }
      }

      // If we replaced response via full refresh above, recompute.
      final effChanges = (response?['changes'] as List<dynamic>?) ?? changes;
      final effDeletions =
          (response?['deletions'] as List<dynamic>?) ?? deletions;
      final effNextToken = (response?['nextToken'] as String?) ?? nextToken;

      _zoneEmptyAtLastPull =
          (lastToken == null) && effChanges.isEmpty && effDeletions.isEmpty;
      if (_zoneEmptyAtLastPull) {
        await _syncMeta.setValue('needsBootstrap', '1');
      }

      final Map<String, Set<String>> remoteIdsByTable = {};
      int insertedCount = 0;
      int updatedCount = 0;
      int skippedCount = 0;
      final Set<String> imageFilenamesToFetch = {};

      for (final change in effChanges) {
        if (change is! Map) continue;

        final record = Map<String, dynamic>.from(change);
        final recordType = record['recordType'] as String?;
        final table = _getTableFromRecordType(recordType);

        if (table == null) {
          _log.warning('Unknown record type: $recordType');
          continue;
        }

        final uuid = record['uuid'] as String;
        record.remove('recordType');
        record['sync_status'] = 'synced';
        remoteIdsByTable.putIfAbsent(table, () => <String>{}).add(uuid);

        final validColumns = await _getTableColumns(db, table);
        if (validColumns.isEmpty) {
          _log.warning(
            'No valid columns found for table $table, skipping record $uuid',
          );
          continue;
        }

        final filteredRecord = _filterToValidColumns(record, validColumns);
        final normalizedRecord = <String, dynamic>{};
        for (final entry in filteredRecord.entries) {
          final key = entry.key;
          final value = entry.value;

          if (value == null) {
            normalizedRecord[key] = null;
          } else if (value is String) {
            normalizedRecord[key] = value;
          } else if (value is int) {
            normalizedRecord[key] = value;
          } else if (value is double) {
            normalizedRecord[key] = value;
          } else if (value is bool) {
            normalizedRecord[key] = value ? 1 : 0;
          } else if (value is num) {
            if (value % 1 == 0) {
              normalizedRecord[key] = value.toInt();
            } else {
              normalizedRecord[key] = value.toDouble();
            }
          } else {
            normalizedRecord[key] = value.toString();
          }
        }

        final finalRecord = normalizedRecord;
        final imageVal = finalRecord['image_path'];
        if (_isAndroid() && _isCustomImageFilename(imageVal)) {
          imageFilenamesToFetch.add(imageVal as String);
        }
        final existing = await db.query(
          table,
          where: 'uuid = ?',
          whereArgs: [uuid],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          final existingRecord = Map<String, dynamic>.from(existing.first);
          final localUpdatedAt = existingRecord['updated_at'] as int? ?? 0;
          final remoteUpdatedAt = finalRecord['updated_at'] as int? ?? 0;

          final bool isSystemSeed =
              (existingRecord['is_system'] == 1 ||
                  existingRecord['is_system'] == true) &&
              (existingRecord['sync_status'] == 'synced') &&
              ((existingRecord['created_at'] as int? ?? 0) == localUpdatedAt);

          if (isSystemSeed || (remoteUpdatedAt > localUpdatedAt)) {
            final mergedRecord = Map<String, dynamic>.from(existingRecord);
            mergedRecord.addAll(finalRecord);
            await db.update(
              table,
              mergedRecord,
              where: 'uuid = ?',
              whereArgs: [uuid],
            );
            updatedCount++;
          } else {
            skippedCount++;
          }
        } else {
          await db.insert(
            table,
            finalRecord,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          insertedCount++;
        }
      }

      _log.info(
        'Pull applied: inserted=$insertedCount updated=$updatedCount skipped=$skippedCount deletions=${effDeletions.length}',
      );
      _lastPullInserted = insertedCount;
      _lastPullUpdated = updatedCount;
      _lastPullSkipped = skippedCount;
      _lastPullDeletions = effDeletions.length;

      // Android Drive: download referenced custom images after applying records.
      if (_isAndroid() && imageFilenamesToFetch.isNotEmpty) {
        try {
          await _channel.invokeMethod('ck_syncImagesDownload', {
            'filenames': imageFilenamesToFetch.toList(),
          });
        } catch (e) {
          _log.warning('Image download failed (Drive): $e');
        }
      }

      for (final uuid in effDeletions) {
        bool found = false;
        for (final table in _syncTables) {
          final existing = await db.query(
            table,
            columns: ['uuid'],
            where: 'uuid = ? AND deleted_at IS NULL',
            whereArgs: [uuid],
            limit: 1,
          );

          if (existing.isNotEmpty) {
            await db.update(
              table,
              {
                'deleted_at': DateTime.now().millisecondsSinceEpoch,
                'updated_at': DateTime.now().millisecondsSinceEpoch,
                'sync_status': 'synced',
              },
              where: 'uuid = ?',
              whereArgs: [uuid],
            );
            found = true;
            break;
          }
        }
        if (!found) {
          _log.warning('Deletion for $uuid not found in any table');
        }
      }

      // IMPORTANT:
      // The "first pull reconciliation" (deleting local system seeds missing on server)
      // is correct for CloudKit bootstrap semantics, but WRONG for Android Drive:
      // Drive sync stores per-table snapshots of *user data*; system seeds are not uploaded,
      // so deleting them would permanently remove built-in suggestions (e.g. "Tomaten").
      if (_isIOS() && lastToken == null && remoteIdsByTable.isNotEmpty) {
        for (final entry in remoteIdsByTable.entries) {
          final table = entry.key;
          final remoteIds = entry.value;
          if (![
            'loc_categories',
            'translations',
            'items',
            'locations',
          ].contains(table))
            continue;
          final locallySeeded = await db.query(
            table,
            columns: ['uuid'],
            where: 'is_system = 1 AND deleted_at IS NULL',
          );
          for (final row in locallySeeded) {
            final id = row['uuid'] as String;
            if (!remoteIds.contains(id)) {
              await db.update(
                table,
                {
                  'deleted_at': DateTime.now().millisecondsSinceEpoch,
                  'updated_at': DateTime.now().millisecondsSinceEpoch,
                  'sync_status': 'synced',
                },
                where: 'uuid = ?',
                whereArgs: [id],
              );
            }
          }
        }
      }

      if (effNextToken != null) {
        await _syncMeta.setValue('serverChangeToken', effNextToken);
      }
    } catch (e, stackTrace) {
      _log.severe('Pull failed', e, stackTrace);
      _lastSyncError = e.toString();
    }
  }

  Future<void> _bootstrapSeeds(Database db) async {
    const seedTables = ['translations', 'loc_categories'];
    for (final table in seedTables) {
      final records = await db.query(
        table,
        where: 'is_system = 1 AND deleted_at IS NULL',
      );
      if (records.isEmpty) continue;
      try {
        final savedUUIDs = await _channel.invokeMethod<List<dynamic>>(
          'ck_pushOps',
          {'table': table, 'records': records},
        );
        if (savedUUIDs != null && savedUUIDs.isNotEmpty) {
          for (final uuid in savedUUIDs) {
            await db.update(
              table,
              {'sync_status': 'synced'},
              where: 'uuid = ?',
              whereArgs: [uuid],
            );
          }
        }
      } catch (e) {
        _log.warning('Bootstrap push failed for $table: $e');
      }
    }
  }

  Future<bool> _hasUserData(Database db) async {
    for (final table in ['loc_categories', 'items', 'locations']) {
      final rows = await db.rawQuery(
        'SELECT COUNT(1) as c FROM $table WHERE is_system = 0 AND deleted_at IS NULL',
      );
      final count = (rows.isNotEmpty ? (rows.first['c'] as int? ?? 0) : 0);
      if (count > 0) return true;
    }
    return false;
  }

  String? _getTableFromRecordType(String? recordType) {
    switch (recordType) {
      case 'Translations':
        return 'translations';
      case 'Items':
        return 'items';
      case 'Locations':
        return 'locations';
      case 'LocCategories':
        return 'loc_categories';
      case 'LocSpecs':
        return 'loc_specs';
      case 'LocSpecValues':
        return 'loc_spec_values';
      default:
        return null;
    }
  }

  Future<List<String>> _getTableColumns(Database db, String table) async {
    if (_tableColumnsCache.containsKey(table)) {
      return _tableColumnsCache[table]!;
    }

    try {
      final result = await db.rawQuery('PRAGMA table_info($table)');
      final columns = result.map((row) => row['name'] as String).toList();
      _tableColumnsCache[table] = columns;
      return columns;
    } catch (e) {
      _log.warning('Failed to get columns for $table: $e');
      try {
        final emptyResult = await db.query(table, limit: 0);
        final columns =
            emptyResult.isEmpty ? <String>[] : emptyResult.first.keys.toList();
        _tableColumnsCache[table] = columns;
        return columns;
      } catch (e2) {
        _log.warning('Fallback also failed for $table: $e2');
        return [];
      }
    }
  }

  Map<String, dynamic> _filterToValidColumns(
    Map<String, dynamic> record,
    List<String> validColumns,
  ) {
    final filtered = <String, dynamic>{};
    for (final column in validColumns) {
      if (record.containsKey(column)) {
        filtered[column] = record[column];
      }
    }
    return filtered;
  }

  bool _isIOS() {
    return !kIsWeb && Platform.isIOS;
  }

  bool _isAndroid() {
    return !kIsWeb && Platform.isAndroid;
  }

  void debouncedSync() {
    _debounceTimer?.cancel();
    final delay =
        _isAndroid()
            ? const Duration(milliseconds: 500)
            : const Duration(seconds: 2);
    _debounceTimer = Timer(delay, () {
      sync();
    });
  }

  /// If a debounced sync is scheduled, run it now (best-effort).
  void flushDebouncedSync() {
    if (_debounceTimer == null) return;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    sync();
  }

  /// Periodically sync while the app is in the foreground (Drive has no push).
  /// Safe to call multiple times.
  void startPeriodicSync({Duration interval = const Duration(seconds: 45)}) {
    if ((!_isIOS() && !_isAndroid())) return;
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(interval, (_) {
      // Don't stack syncs; sync() is already guarded by _isSyncing.
      sync();
    });
  }

  void stopPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  void dispose() {
    _debounceTimer?.cancel();
    _periodicTimer?.cancel();
  }

  bool get isSyncing => _isSyncing;

  Future<bool> waitForSync({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (!_isSyncing) {
      return true;
    }

    final startTime = DateTime.now();
    while (_isSyncing) {
      if (DateTime.now().difference(startTime) > timeout) {
        _log.warning('Sync wait timeout after ${timeout.inSeconds}s');
        return false;
      }
      await Future.delayed(const Duration(milliseconds: 100));
    }
    return true;
  }

  Future<List<Map<String, dynamic>>?> listDriveFiles() async {
    if (!_isAndroid()) {
      _log.warning('listDriveFiles is only available on Android');
      return null;
    }

    try {
      // Ensure Drive is initialized; ck_listFiles requires a ready Drive service.
      var status = await _channel.invokeMethod<String>('ck_status');
      if (status != 'available') {
        try {
          status = await _channel.invokeMethod<String>('ck_init');
        } catch (e) {
          _log.warning('Drive init failed before listing files: $e');
          return null;
        }
        if (status != 'available') {
          return null;
        }
      }

      final files = await _channel.invokeMethod<List<dynamic>>('ck_listFiles');
      if (files == null) {
        return null;
      }

      final fileList =
          files.map((file) {
            if (file is Map) {
              return Map<String, dynamic>.from(file);
            }
            return <String, dynamic>{};
          }).toList();

      return fileList;
    } catch (e, stackTrace) {
      // Treat as debug signal; do not crash UI.
      _log.warning('Failed to list Drive files: $e', e, stackTrace);
      return null;
    }
  }

  /// Debug helper: returns current sync service status (both platforms) and does not throw.
  Future<String> debugStatus() async {
    try {
      final status = await _channel.invokeMethod<String>('ck_status');
      return status ?? 'null';
    } catch (e) {
      return 'error: $e';
    }
  }

  /// Debug helper: attempts to initialize sync service and returns the status string or an error.
  Future<String> debugInit() async {
    try {
      final status = await _channel.invokeMethod<String>('ck_init');
      return status ?? 'null';
    } catch (e) {
      return 'error: $e';
    }
  }

  /// Android-only: returns native Drive debug info (email / selected account / readiness).
  Future<Map<String, dynamic>?> debugDriveState() async {
    if (!_isAndroid()) return null;
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'ck_debugState',
      );
      if (res == null) return null;
      return Map<String, dynamic>.from(res);
    } catch (e) {
      return <String, dynamic>{'error': e.toString()};
    }
  }

  /// Returns pending record counts per sync table (useful to verify that local changes are queued to push).
  Future<Map<String, int>> debugPendingCounts() async {
    final result = <String, int>{};
    try {
      final db = await _dbHelper.database;
      for (final table in _syncTables) {
        final rows = await db.rawQuery(
          "SELECT COUNT(*) as c FROM $table WHERE sync_status = 'pending' AND deleted_at IS NULL",
        );
        final count = (rows.isNotEmpty ? rows.first['c'] : 0) as int? ?? 0;
        result[table] = count;
      }
    } catch (e) {
      // ignore
    }
    return result;
  }

  Map<String, dynamic> debugLastSyncState() {
    return {
      'isSyncing': _isSyncing,
      'lastSyncStartedAt': _lastSyncStartedAt,
      'lastSyncFinishedAt': _lastSyncFinishedAt,
      'lastSyncError': _lastSyncError,
      'lastPullInserted': _lastPullInserted,
      'lastPullUpdated': _lastPullUpdated,
      'lastPullSkipped': _lastPullSkipped,
      'lastPullDeletions': _lastPullDeletions,
      'lastPushSaved': _lastPushSaved,
      'lastPushDeleted': _lastPushDeleted,
    };
  }

  Future<Map<String, dynamic>?> resetAndroidDriveAppDataFolder() async {
    if (!_isAndroid()) return null;
    try {
      final res = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'ck_resetDrive',
      );
      return res?.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      _log.warning('Reset Drive failed: $e');
      return null;
    }
  }

  Future<void> clearServerChangeToken() async {
    try {
      await _syncMeta.deleteValue('serverChangeToken');
      await _syncMeta.deleteValue('androidLastFullPullAt');
    } catch (_) {}
  }

  /// Marks all non-deleted user records as pending so they will be pushed.
  Future<void> forceMarkAllUserDataPending() async {
    final db = await _dbHelper.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final table in _syncTables) {
      try {
        final cols = await _getTableColumns(db, table);
        final hasDeletedAt = cols.contains('deleted_at');
        final hasIsSystem = cols.contains('is_system');

        final whereParts = <String>[];
        if (hasDeletedAt) whereParts.add('deleted_at IS NULL');
        // Only exclude system seeds when the table actually has is_system
        if (hasIsSystem) whereParts.add('(is_system = 0 OR is_system IS NULL)');
        final where = whereParts.isEmpty ? null : whereParts.join(' AND ');

        await db.update(table, {
          'sync_status': 'pending',
          'updated_at': now,
        }, where: where);
      } catch (e) {
        _log.warning('forceMarkAllUserDataPending failed for $table: $e');
      }
    }
  }
}
