import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../services/sync_engine.dart';
import '../widgets/transfer_flow.dart';
import '../l10n/localizations.dart';

// Enable sync debug tools even in release builds by passing:
// flutter run/build ... --dart-define=ENABLE_SYNC_DEBUG=true
const bool _enableSyncDebug = bool.fromEnvironment(
  'ENABLE_SYNC_DEBUG',
  defaultValue: false,
);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showDriveFiles(BuildContext context) async {
    final tr = AppLocalizations.of(context);
    List<Map<String, dynamic>>? files;
    try {
      files = await SyncEngine().listDriveFiles();
    } catch (e) {
      files = null;
    }
    if (!context.mounted) return;

    final text =
        (files == null)
            ? tr.translate('trn_driveFilesNotAvailable')
            : (files.isEmpty)
            ? tr.translate('trn_driveFilesEmpty')
            : files
                .map(
                  (f) =>
                      '- ${f['name']}  (size=${f['size']}, modified=${f['modifiedDate']})',
                )
                .join('\n');

    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: Text(tr.translate('trn_driveAppDataFolderTitle')),
            content: SingleChildScrollView(child: Text(text)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr.translate('trn_okBtn')),
              ),
            ],
          ),
    );
  }

  Future<void> _runSyncNow(BuildContext context) async {
    final tr = AppLocalizations.of(context);
    try {
      await SyncEngine().sync();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr.translate('trn_syncCompleted'))),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr.translate('trn_syncFailed')}: $e')),
      );
    }
  }

  Future<void> _showDriveDebug(BuildContext context) async {
    final tr = AppLocalizations.of(context);
    final engine = SyncEngine();
    final status = await engine.debugStatus();
    final init = await engine.debugInit();
    final native = await engine.debugDriveState();
    final pending = await engine.debugPendingCounts();
    final lastSync = engine.debugLastSyncState();
    final files = await engine.listDriveFiles();

    final filesText =
        (files == null)
            ? tr.translate('trn_driveFilesNotAvailable')
            : (files.isEmpty)
            ? tr.translate('trn_driveFilesEmpty')
            : files
                .map(
                  (f) =>
                      '- ${f['name']}  (size=${f['size']}, modified=${f['modifiedDate']})',
                )
                .join('\n');

    if (!context.mounted) return;
    showDialog(
      context: context,
      builder:
          (_) => AlertDialog(
            title: Text(tr.translate('trn_driveAppDataFolderTitle')),
            content: SingleChildScrollView(
              child: Text(
                'ck_status: $status\nck_init: $init\n'
                'native: ${native ?? {}}\n\n'
                'pending: $pending\n\n'
                'lastSync: $lastSync\n\n'
                '$filesText',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr.translate('trn_okBtn')),
              ),
            ],
          ),
    );
  }

  Future<void> _resetDriveAndRepush(BuildContext context) async {
    final tr = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Reset Drive'),
            content: const Text(
              'Deletes ALL StoreWise files in Google Drive appDataFolder and re-pushes local data.\n\nUse only for debugging.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(tr.translate('trn_cancel')),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(tr.translate('trn_yes')),
              ),
            ],
          ),
    );
    if (ok != true || !context.mounted) return;

    final engine = SyncEngine();
    await engine.forceMarkAllUserDataPending();
    final resetResult = await engine.resetAndroidDriveAppDataFolder();
    await engine.sync();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Drive reset: $resetResult; sync triggered')),
    );
  }

  Future<void> _forceFullPull(BuildContext context) async {
    final engine = SyncEngine();
    await engine.clearServerChangeToken();
    await engine.sync();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Force full pull triggered (token cleared)'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSyncDebug = kDebugMode || _enableSyncDebug;
    final tr = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.translate('trn_settingsTitle')),
        actions: [
          IconButton(
            icon: Image.asset(
              'assets/images/transfer_icon.png',
              width: 42,
              height: 42,
            ),
            onPressed: () => TransferFlow.showTransferDialog(context),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr.translate('trn_backBtn')),
            ),
            if (showSyncDebug) ...[
              const SizedBox(height: 24),
              Text(
                tr.translate('trn_debugDriveSync'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _runSyncNow(context),
                child: Text(tr.translate('trn_syncNow')),
              ),
              ElevatedButton(
                onPressed: () => _showDriveFiles(context),
                child: Text(tr.translate('trn_driveShowFiles')),
              ),
              ElevatedButton(
                onPressed: () => _showDriveDebug(context),
                child: Text(tr.translate('trn_driveDebugStatusInit')),
              ),
              ElevatedButton(
                onPressed: () => _resetDriveAndRepush(context),
                child: const Text('Reset Drive (debug)'),
              ),
              ElevatedButton(
                onPressed: () => _forceFullPull(context),
                child: const Text('Force Full Pull (debug)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
