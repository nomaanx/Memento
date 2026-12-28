import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memento/core/services/widget_snapshot_service.dart';
import 'package:memento/core/sync/sync_engine.dart';
import 'package:memento/features/capture/voice_capture_service.dart';
import 'package:memento/features/connectors/github_connector.dart';

void main() {
  test('GitHubCommitItem parses commit JSON safely', () {
    final item = GitHubCommitItem.fromJson({
      'sha': 'abcdef1234567890',
      'html_url': 'https://github.com/signalfoundry/memento/commit/abcdef1',
      'commit': {'message': 'feat: add sync engine\n\nDetails'},
    });
    expect(item.sha, 'abcdef1');
    expect(item.message, 'feat: add sync engine');
  });

  test('VoiceCaptureService parses revenue, decision, and engineer tasks offline', () {
    final rev = VoiceCaptureService.parseOffline('Closed deal revenue 50000 from client');
    expect(rev.type, 'revenue');
    expect(rev.amount, 50000.0);
    expect(rev.roleTag, 'BDE');

    final eng = VoiceCaptureService.parseOffline('Fix flutter bug and deploy PR 12');
    expect(eng.type, 'task');
    expect(eng.roleTag, 'Engineer');
  });

  test('SyncEngine LWW preserves pending local edits and applies newer remote tombstones', () {
    final t1 = DateTime.utc(2026, 12, 28, 10, 0);
    final t2 = DateTime.utc(2026, 12, 28, 11, 0);

    final localPending = SyncRecord(id: '1', updatedAt: t1, syncState: 'pending');
    final remoteSame = SyncRecord(id: '1', updatedAt: t1, syncState: 'synced');
    expect(SyncEngine.resolveLww(local: localPending, remote: remoteSame).syncState, 'pending');

    final remoteNewerTombstone = SyncRecord(id: '1', updatedAt: t2, deletedAt: t2, syncState: 'synced');
    final resolved = SyncEngine.resolveLww(local: localPending, remote: remoteNewerTombstone);
    expect(resolved.deletedAt, t2);
  });

  test('WidgetSnapshotService serializes snapshot JSON to SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});
    await WidgetSnapshotService.saveSnapshot(
      const WidgetSnapshot(
        paceDeltaText: '+18K ahead',
        paceStatus: 'on_pace',
        nextProtectedLabel: 'Asr · 16:45',
        topTaskTitle: 'Ship SignalOS',
        topTaskLeverage: '12,500/hr',
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(WidgetSnapshotService.prefsKey);
    expect(raw, isNotNull);
    final decoded = jsonDecode(raw!) as Map<String, dynamic>;
    expect(decoded['paceStatus'], 'on_pace');
    expect(decoded['topTaskLeverage'], '12,500/hr');
  });
}
