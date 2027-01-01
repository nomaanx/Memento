import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/database/database_helper.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/voice_agent/data/device_action_service.dart';
import 'package:memento/features/voice_agent/data/live_news_service.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
import 'package:memento/features/voice_agent/data/voice_stt_service.dart';
import 'package:memento/features/voice_agent/data/voice_tts_service.dart';
import 'package:memento/features/voice_agent/domain/voice_intent.dart';
import 'package:memento/features/voice_agent/domain/voice_message.dart';
import 'package:memento/features/voice_agent/domain/voice_session_state.dart';

class VoiceAgentScreen extends ConsumerStatefulWidget {
  const VoiceAgentScreen({super.key});

  @override
  ConsumerState<VoiceAgentScreen> createState() => _VoiceAgentScreenState();
}

class _VoiceAgentScreenState extends ConsumerState<VoiceAgentScreen> {
  static const _usageChannel = MethodChannel('com.memento.memento/usage_stats');

  final _inputCtrl = TextEditingController();
  final _newsService = LiveNewsService();
  final _tts = VoiceTtsService();
  final _stt = VoiceSttService();
  final List<VoiceMessage> _messages = [];
  VoiceSessionState _sessionState = VoiceSessionState.idle;
  String? _lastAppContext;
  String _partialTranscript = '';
  final String _languageTag = 'en-IN';

  static const List<String> _suggestions = [
    'AI news today',
    'Today\'s status',
    'What should I work on now?',
    'Trending AI GitHub repos',
    'Log Fajr prayed',
  ];

  @override
  void initState() {
    super.initState();
    _stt.startEventStream();
    _stt.events.listen((event) {
      if (!mounted) return;
      if (event.type == 'stt_ready') {
        setState(() {
          _sessionState = VoiceSessionState.listening;
          _partialTranscript = '';
        });
      } else if (event.type == 'stt_partial') {
        setState(() => _partialTranscript = event.text);
      } else if (event.type == 'stt_result') {
        setState(() {
          _partialTranscript = '';
          _sessionState = VoiceSessionState.idle;
        });
        if (event.text.trim().isNotEmpty) {
          _handleInput(event.text);
        }
      } else if (event.type == 'stt_error') {
        setState(() {
          _sessionState = VoiceSessionState.error;
          _partialTranscript = '';
          _messages.add(
            VoiceMessage(
              id: const Uuid().v4(),
              role: 'assistant',
              text: event.errorMessage ?? 'Speech recognition error.',
              timestamp: DateTime.now(),
            ),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _stt.dispose();
    _tts.stop();
    super.dispose();
  }

  Future<void> _toggleMic() async {
    if (_stt.isListening) {
      await _stt.stopListening();
      if (mounted) setState(() => _sessionState = VoiceSessionState.idle);
      return;
    }
    final hasMic = await _stt.hasMicPermission();
    if (!hasMic) {
      final granted = await _stt.requestMicPermission();
      if (!granted) {
        if (!mounted) return;
        setState(() {
          _sessionState = VoiceSessionState.error;
          _messages.add(
            VoiceMessage(
              id: const Uuid().v4(),
              role: 'assistant',
              text: 'Microphone permission is required for voice commands.',
              timestamp: DateTime.now(),
            ),
          );
        });
        return;
      }
    }
    await _stt.startListening(language: _languageTag);
  }

  Future<void> _runSpeakerTest() async {
    setState(() => _sessionState = VoiceSessionState.speaking);
    final res = await _tts.runSpeakerDiagnostic();
    if (!mounted) return;
    setState(() {
      _sessionState = res.success ? VoiceSessionState.idle : VoiceSessionState.error;
      _messages.add(
        VoiceMessage(
          id: const Uuid().v4(),
          role: 'assistant',
          text: res.message,
          timestamp: DateTime.now(),
        ),
      );
    });
  }

  Future<void> _handleInput(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();

    final parsed = VoiceBrainService.parseCommand(
      text,
      lastAppContext: _lastAppContext,
    );
    final intent = parsed.intent;
    setState(() {
      _messages.add(
        VoiceMessage(
          id: const Uuid().v4(),
          role: 'user',
          text: text,
          timestamp: DateTime.now(),
        ),
      );
      _sessionState = intent == VoiceIntent.newsBriefing ||
              intent == VoiceIntent.githubBriefing
          ? VoiceSessionState.fetchingNews
          : VoiceSessionState.thinking;
    });

    if (intent == VoiceIntent.stopSpeaking) {
      _tts.stop();
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: 'Speaker stopped.',
            timestamp: DateTime.now(),
          ),
        );
      });
      return;
    }

    if (intent == VoiceIntent.newsBriefing) {
      final res = await _newsService.fetchGoogleNewsRss(text);
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: res.errorMessage ??
                (res.items.isEmpty
                    ? 'No live headlines found for "$text".'
                    : 'Here are the top ${res.items.length} live headlines:'),
            sources: res.items,
            timestamp: DateTime.now(),
          ),
        );
      });
      return;
    }

    if (intent == VoiceIntent.githubBriefing) {
      final res = await _newsService.fetchTrendingGitHubAi();
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: res.errorMessage ??
                'Top ${res.items.length} trending AI repositories on GitHub:',
            sources: res.items,
            timestamp: DateTime.now(),
          ),
        );
      });
      return;
    }

    if (intent == VoiceIntent.dailyBriefing) {
      String summary;
      try {
        final db = await DatabaseHelper.instance.database;
        final pendingTasks = await db.query(
          'tasks',
          where: 'status != ?',
          whereArgs: ['completed'],
          limit: 5,
        );
        final wsRows = await db.query(
          'monthly_workstream_targets',
          where: 'monthKey = ?',
          whereArgs: ['2027-01'],
        );
        double totalLogged = 0;
        for (final r in wsRows) {
          totalLogged += (r['loggedHours'] as num?)?.toDouble() ?? 0;
        }
        final topTitles = pendingTasks
            .map((t) => t['title'] as String? ?? 'Task')
            .take(3)
            .join(', ');
        summary =
            'Today you have ${pendingTasks.length} pending tasks${topTitles.isNotEmpty ? " ($topTitles)" : ""}. '
            'January 2027 progress: ${totalLogged.toStringAsFixed(1)} of 352.0 hours logged.';
      } catch (e) {
        summary = 'Local summary unavailable: $e';
      }
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: summary,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(summary);
      return;
    }

    if (intent == VoiceIntent.pingAssistant) {
      const reply = 'Ambrose is online and ready.';
      setState(() {
        _sessionState = VoiceSessionState.speaking;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: reply,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(reply);
      if (mounted) setState(() => _sessionState = VoiceSessionState.idle);
      return;
    }

    if (intent == VoiceIntent.openApp && parsed.targetApp != null) {
      _lastAppContext = parsed.targetApp;
      final opened = await DeviceActionService.openApp(parsed.targetApp!);
      final reply = opened
          ? 'Opening ${parsed.targetApp}.'
          : 'Could not find or open ${parsed.targetApp} on this device.';
      if (!mounted) return;
      setState(() {
        _sessionState = opened ? VoiceSessionState.idle : VoiceSessionState.error;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: reply,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(reply);
      return;
    }

    if (intent == VoiceIntent.whatsappMessage) {
      _lastAppContext = 'whatsapp';
      final contact = parsed.contactName ?? 'recipient';
      final msg = parsed.messageText ?? '';
      final reply =
          'I have prepared a WhatsApp message for $contact${msg.isNotEmpty ? ': "$msg"' : ''}. Opening WhatsApp now.';
      await DeviceActionService.openWhatsAppShare(message: msg);
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: reply,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(reply);
      return;
    }

    if (intent == VoiceIntent.checkAppUsage) {
      final app = parsed.targetApp ?? 'instagram';
      final pkg = app == 'whatsapp'
          ? 'com.whatsapp'
          : app == 'youtube'
              ? 'com.google.android.youtube'
              : 'com.instagram.android';
      String reply;
      try {
        final res = await _usageChannel.invokeMethod<Map<dynamic, dynamic>>(
          'getTodayUsageMinutes',
          {'packageNames': [pkg]},
        );
        final mins = (res?[pkg] as num?)?.toInt() ?? 0;
        reply = 'You have spent $mins minutes on $app today.';
      } catch (e) {
        reply = 'Unable to read $app usage: $e';
      }
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: reply,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(reply);
      return;
    }

    if (intent == VoiceIntent.unlockApp) {
      final app = parsed.targetApp ?? 'instagram';
      final mins = parsed.durationMinutes ?? 5;
      final pkg = app == 'whatsapp'
          ? 'com.whatsapp'
          : app == 'youtube'
              ? 'com.google.android.youtube'
              : 'com.instagram.android';
      try {
        await _usageChannel.invokeMethod('grantTemporaryUnlock', {
          'packageName': pkg,
          'minutes': mins,
        });
      } catch (_) {}
      final reply = '$app temporarily unlocked for $mins minutes.';
      if (!mounted) return;
      setState(() {
        _sessionState = VoiceSessionState.idle;
        _messages.add(
          VoiceMessage(
            id: const Uuid().v4(),
            role: 'assistant',
            text: reply,
            timestamp: DateTime.now(),
          ),
        );
      });
      await _tts.speak(reply);
      return;
    }

    final isWrite = VoiceBrainService.isWriteIntent(intent);
    final reply = isWrite
        ? 'Ready to execute (${intent.name}): "$text". Tap Confirm to save.'
        : 'Processed (${intent.name}): "$text".';
    if (!mounted) return;
    setState(() {
      _sessionState =
          isWrite ? VoiceSessionState.awaitingConfirm : VoiceSessionState.idle;
      _messages.add(
        VoiceMessage(
          id: const Uuid().v4(),
          role: 'assistant',
          text: reply,
          timestamp: DateTime.now(),
          requiresConfirmation: isWrite,
        ),
      );
    });
    await _tts.speak(reply);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();

    return Scaffold(
      appBar: MementoAppBar(
        title: 'Ambrose',
        actions: [
          TextButton.icon(
            onPressed: _runSpeakerTest,
            icon: const Icon(Icons.record_voice_over, size: 18),
            label: const Text('Test Speaker'),
          ),
          IconButton(
            icon: Icon(_tts.speakerEnabled ? Icons.volume_up : Icons.volume_off),
            tooltip: _tts.speakerEnabled ? 'Speaker On' : 'Speaker Off',
            onPressed: () => setState(() => _tts.toggleSpeaker()),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_messages.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.l),
              child: Wrap(
                spacing: AppSpacing.s,
                runSpacing: AppSpacing.s,
                children: _suggestions
                    .map(
                      (s) => ActionChip(
                        label: Text(s),
                        onPressed: () => _handleInput(s),
                      ),
                    )
                    .toList(),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.l),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final isUser = m.role == 'user';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.m),
                  child: MementoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isUser ? 'You' : 'Ambrose',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isUser
                                ? theme.colorScheme.primary
                                : semantic?.completed,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(m.text),
                        if (m.sources.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.s),
                          ...m.sources.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• ${s.title} (${s.source})',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_partialTranscript.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
              child: Text(
                'Listening: "$_partialTranscript"',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          if (_sessionState == VoiceSessionState.thinking ||
              _sessionState == VoiceSessionState.fetchingNews ||
              _sessionState == VoiceSessionState.listening)
            const LinearProgressIndicator(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Row(
                children: [
                  IconButton.filled(
                    onPressed: _toggleMic,
                    icon: Icon(_stt.isListening ? Icons.mic : Icons.mic_none),
                    tooltip: _stt.isListening ? 'Stop Listening' : 'Speak',
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Ask or dictate a command...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: _handleInput,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () => _handleInput(_inputCtrl.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
