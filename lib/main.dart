import 'package:ethan_sync/ethan_sync.dart';
import 'package:health/app_identity.dart';
import 'package:health/screens/health_notes_home.dart';
import 'package:health/sync/sync_config.dart';

void main() {
  const SyncedAppLaunch(
    appName: AppIdentity.displayName,
    syncConfig: buildHealthNotesSyncConfig,
    home: HealthNotesHome(),
  ).launch();
}
