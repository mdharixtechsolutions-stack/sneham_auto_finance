import 'dart:convert';
import 'dart:math';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'api_service.dart';

class QueuedOfflineEvent {
  final String clientEventId;
  final String eventType;
  final Map<String, dynamic> payload;
  final String createdAt;

  QueuedOfflineEvent({
    required this.clientEventId,
    required this.eventType,
    required this.payload,
    required this.createdAt,
  });
}

class SyncResult {
  final int syncedCount;
  final int conflictCount;
  final int failedCount;
  final int remainingCount;
  final List<String> errors;

  SyncResult({
    required this.syncedCount,
    required this.conflictCount,
    required this.failedCount,
    required this.remainingCount,
    required this.errors,
  });
}

class AppUpdateInfo {
  final String installedVersion;
  final String latestVersion;
  final String minSupportedVersion;
  final bool forceUpdate;
  final String downloadUrl;
  final String notes;

  AppUpdateInfo({
    required this.installedVersion,
    required this.latestVersion,
    required this.minSupportedVersion,
    required this.forceUpdate,
    required this.downloadUrl,
    required this.notes,
  });
}

class OfflineQueueService {
  OfflineQueueService._();

  static Database? _db;
  static final Random _random = Random();

  static String generateClientUuid() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final rand = _random.nextInt(0xFFFFFFFF).toRadixString(16).padLeft(8, '0');
    return 'MOB-$ts-$rand';
  }

  static Future<Database> _getDb() async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, '360auto_offline.db');
    _db = await openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE IF NOT EXISTS offline_queue ('
          'client_event_id TEXT PRIMARY KEY, '
          'event_type TEXT NOT NULL, '
          'payload TEXT NOT NULL, '
          'created_at TEXT NOT NULL'
          ')',
        );
      },
    );
    return _db!;
  }

  static Future<QueuedOfflineEvent> enqueue(
    String eventType,
    Map<String, dynamic> payload,
  ) async {
    final clientEventId = (payload['clientUuid'] ??
            payload['client_uuid'] ??
            generateClientUuid())
        .toString();
    final mergedPayload = <String, dynamic>{
      ...payload,
      'clientUuid': clientEventId,
      'client_uuid': clientEventId,
    };
    final createdAt = DateTime.now().toIso8601String();
    final db = await _getDb();
    await db.insert(
      'offline_queue',
      {
        'client_event_id': clientEventId,
        'event_type': eventType,
        'payload': jsonEncode(mergedPayload),
        'created_at': createdAt,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return QueuedOfflineEvent(
      clientEventId: clientEventId,
      eventType: eventType,
      payload: mergedPayload,
      createdAt: createdAt,
    );
  }

  static Future<List<QueuedOfflineEvent>> getQueuedEvents() async {
    final db = await _getDb();
    final rows = await db.query('offline_queue', orderBy: 'created_at ASC');
    return rows.map((row) {
      Map<String, dynamic> decoded = {};
      try {
        decoded =
            jsonDecode(row['payload']?.toString() ?? '{}') as Map<String, dynamic>;
      } catch (_) {}
      return QueuedOfflineEvent(
        clientEventId: row['client_event_id'].toString(),
        eventType: row['event_type'].toString(),
        payload: decoded,
        createdAt: row['created_at'].toString(),
      );
    }).toList();
  }

  static Future<void> removeEvent(String clientEventId) async {
    final db = await _getDb();
    await db.delete(
      'offline_queue',
      where: 'client_event_id = ?',
      whereArgs: [clientEventId],
    );
  }

  static Future<SyncResult> flushQueue() async {
    final events = await getQueuedEvents();
    var syncedCount = 0;
    var conflictCount = 0;
    var failedCount = 0;
    final errors = <String>[];

    for (final event in events) {
      final endpoint = event.eventType == 'receipt'
          ? '/api/receipts'
          : event.eventType == 'followup'
              ? '/api/followups'
              : null;
      if (endpoint == null) {
        failedCount++;
        errors.add('${event.clientEventId}: unsupported event type "${event.eventType}"');
        continue;
      }

      try {
        final body = <String, dynamic>{
          ...event.payload,
          'clientUuid': event.clientEventId,
          'client_uuid': event.clientEventId,
          if (event.eventType == 'receipt') 'syncSource': 'offline_sync',
        };
        final result = await ApiService.request(
          endpoint,
          method: 'POST',
          body: body,
        );
        if (result['conflict'] == true) conflictCount++;
        await removeEvent(event.clientEventId);
        syncedCount++;
      } catch (e) {
        failedCount++;
        errors.add('${event.clientEventId}: $e');
      }
    }

    final remaining = await getQueuedEvents();
    return SyncResult(
      syncedCount: syncedCount,
      conflictCount: conflictCount,
      failedCount: failedCount,
      remainingCount: remaining.length,
      errors: errors,
    );
  }

  static int compareVersions(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va - vb;
    }
    return 0;
  }

  static Future<AppUpdateInfo> checkForAppUpdate() async {
    var installedVersion = '2.1.1';
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (pkg.version.isNotEmpty) installedVersion = pkg.version;
    } catch (_) {}

    final info = await ApiService.request('/api/app-releases');
    final config = (info['config'] as Map<String, dynamic>?) ?? {};
    final latest = (info['latest'] as Map<String, dynamic>?) ?? {};
    final minVersion = config['minSupportedVersion']?.toString() ?? '2.0.0';
    final forceUpdate = (config['forceUpdate'] == true) &&
        compareVersions(installedVersion, minVersion) < 0;

    return AppUpdateInfo(
      installedVersion: installedVersion,
      latestVersion: latest['versionName']?.toString() ?? installedVersion,
      minSupportedVersion: minVersion,
      forceUpdate: forceUpdate,
      downloadUrl: config['effectiveDownloadUrl']?.toString() ?? '',
      notes: latest['notes']?.toString() ?? '',
    );
  }
}
