import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:memento/core/data/reset_and_seed_2027.dart';
import 'package:memento/features/voice_agent/data/live_news_service.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
import 'package:memento/features/voice_agent/data/voice_tts_service.dart';
import 'package:memento/features/voice_agent/domain/voice_intent.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('ResetAndSeed2027', () {
    test('wipes legacy rows and seeds ONLY nomanshaikh0998@gmail.com with 16 categories & 12 months', () async {
      SharedPreferences.setMockInitialValues({});
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('CREATE TABLE projects (id TEXT PRIMARY KEY, name TEXT NOT NULL, description TEXT, priority TEXT, progress REAL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
          await db.execute('CREATE TABLE events (id TEXT PRIMARY KEY, title TEXT NOT NULL, startTime INTEGER NOT NULL, endTime INTEGER NOT NULL, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
          await db.execute('CREATE TABLE goals (id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT, targetValue REAL, currentValue REAL, unit TEXT, startDate INTEGER, deadline INTEGER, status TEXT, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
          await db.execute('CREATE TABLE tasks (id TEXT PRIMARY KEY, title TEXT NOT NULL, priority TEXT, status TEXT, dueDate INTEGER, createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL, userId TEXT NOT NULL)');
          await db.execute('CREATE TABLE routine_blocks (id TEXT PRIMARY KEY, userId TEXT NOT NULL, title TEXT NOT NULL, category TEXT NOT NULL, startMinutes INTEGER NOT NULL, durationMinutes INTEGER NOT NULL, isProtected INTEGER NOT NULL DEFAULT 0)');
        },
      );

      await db.insert('tasks', {
        'id': 'legacy_1',
        'title': 'Old Task',
        'createdAt': 1,
        'updatedAt': 1,
        'userId': 'old_uid',
      });

      // Other email: wipes but does NOT seed
      final otherRes = await ResetAndSeed2027.execute(
        userId: 'other_uid',
        userEmail: 'other@example.com',
        rawDatabaseOverride: db,
      );
      expect(otherRes.wiped, isTrue);
      expect(otherRes.seeded, isFalse);
      expect((await db.query('tasks')).isEmpty, isTrue);

      // Owner email: wipes & seeds 16 goals + 12 monthly tasks + 7 routine blocks
      final ownerRes = await ResetAndSeed2027.execute(
        userId: 'noman_uid',
        userEmail: kOwnerEmail,
        rawDatabaseOverride: db,
      );
      expect(ownerRes.wiped, isTrue);
      expect(ownerRes.seeded, isTrue);
      expect(ownerRes.goalsSeeded, 16);
      expect(ownerRes.tasksSeeded, 12);
      expect(ownerRes.routineBlocksSeeded, 7);

      await db.close();
    });
  });

  group('LiveNewsService & VoiceBrainService & VoiceTtsService', () {
    test('parseRssXml extracts real RSS items', () {
      const xml = '''
      <rss><channel>
        <item>
          <title>AI Agents in 2027</title>
          <link>https://example.com/ai</link>
          <source>TechNews</source>
          <pubDate>Mon, 28 Dec 2026 10:00:00 GMT</pubDate>
        </item>
      </channel></rss>''';
      final items = LiveNewsService.parseRssXml(xml);
      expect(items.length, 1);
      expect(items.first.title, 'AI Agents in 2027');
      expect(items.first.source, 'TechNews');
    });

    test('VoiceBrainService classifies intents accurately', () {
      expect(VoiceBrainService.classifyIntent('AI news today'), VoiceIntent.newsBriefing);
      expect(VoiceBrainService.classifyIntent('Trending AI GitHub repos'), VoiceIntent.githubBriefing);
      expect(VoiceBrainService.classifyIntent('Today\'s status'), VoiceIntent.queryStatus);
      expect(VoiceBrainService.classifyIntent('Log Fajr prayed'), VoiceIntent.logRoutine);
      expect(VoiceBrainService.classifyIntent('Stop speaking'), VoiceIntent.stopSpeaking);
    });

    test('VoiceTtsService strips markdown and URLs for natural speech', () {
      final spoken = VoiceTtsService.formatForSpeech('**Hello** #World https://example.com');
      expect(spoken, 'Hello World');
    });
  });
}
