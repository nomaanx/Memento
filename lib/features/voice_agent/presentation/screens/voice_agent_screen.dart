import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:memento/core/theme/app_colors.dart';
import 'package:memento/core/theme/app_spacing.dart';
import 'package:memento/core/widgets/memento_app_bar.dart';
import 'package:memento/core/widgets/memento_card.dart';
import 'package:memento/features/voice_agent/data/live_news_service.dart';
import 'package:memento/features/voice_agent/data/voice_brain_service.dart';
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
  final _inputCtrl = TextEditingController();
  final _newsService = LiveNewsService();
  final _tts = VoiceTtsService();
  final List<VoiceMessage> _messages = [];
  VoiceSessionState _sessionState = VoiceSessionState.idle;

  static const List<String> _suggestions = [
    'AI news today',
    'Today\'s status',
    'What should I work on now?',
    'Trending AI GitHub repos',
    'Log Fajr prayed',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleInput(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();

    final intent = VoiceBrainService.classifyIntent(text);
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

    final isWrite = VoiceBrainService.isWriteIntent(intent);
    if (!mounted) return;
    setState(() {
      _sessionState =
          isWrite ? VoiceSessionState.awaitingConfirm : VoiceSessionState.idle;
      _messages.add(
        VoiceMessage(
          id: const Uuid().v4(),
          role: 'assistant',
          text: isWrite
              ? 'Ready to execute (${intent.name}): "$text". Tap Confirm to save.'
              : 'Processed (${intent.name}): "$text".',
          timestamp: DateTime.now(),
          requiresConfirmation: isWrite,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<MementoSemanticColors>();

    return Scaffold(
      appBar: MementoAppBar(
        title: 'SignalDesk Voice Agent',
        actions: [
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
                          isUser ? 'You' : 'SignalDesk AI',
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
          if (_sessionState == VoiceSessionState.thinking ||
              _sessionState == VoiceSessionState.fetchingNews)
            const LinearProgressIndicator(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Row(
                children: [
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
