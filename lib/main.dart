import 'package:ethan_sync/ethan_sync.dart';
import 'package:ethan_utils/ethan_utils.dart';
import 'package:health/app_identity.dart';
import 'package:health/screens/health_notes_home.dart';
import 'package:health/sync/import_legacy_sqlite.dart';
import 'package:health/sync/powersync_schema.dart';

const _log = ELogger('HealthNotesSync');

void main() {
  SyncedAppLaunch(
    appName: AppIdentity.displayName,
    syncConfig: (preferences) => DotEnvSyncBootstrap.build(
      preferences: preferences,
      appName: AppIdentity.syncAppName,
      localDatabaseStem: AppIdentity.localDatabaseStem,
      powersyncPort: 8086,
      postgrestPort: 3009,
      schema: healthNotesSchema,
      upload: UploadSettings(
        strategy: TieredBatchUploadStrategy(
          dependencies: const {
            'user_profiles': {},
            'health_notes': {},
            'check_ins': {},
            'check_in_metrics': {},
            'conditions': {},
            'condition_entries': {'conditions'},
            'medication_schedules': {},
            'health_tool_categories': {},
            'health_tools': {'health_tool_categories'},
          },
        ),
      ),
      startupHooks: [importLegacySqliteIfNeeded],
      onSyncError: _log.warn,
    ),
    home: const HealthNotesHome(),
  ).launch();
}
