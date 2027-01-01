import 'dart:async';
import 'package:flutter/services.dart';

/// Events emitted by the native Android SpeechRecognizer bridge.
class SttEvent {
  final String type;
  final String text;
  final bool isFinal;
  final double? rms;
  final String? errorMessage;

  const SttEvent({
    required this.type,
    this.text = '',
    this.isFinal = false,
    this.rms,
    this.errorMessage,
  });
}

/// Real Android Speech-to-Text service backed by `AmbroseVoiceChannel`.
class VoiceSttService {
  static const MethodChannel _channel =
      MethodChannel('com.memento.memento/ambrose_voice');
  static const EventChannel _events =
      EventChannel('com.memento.memento/ambrose_voice_events');

  StreamSubscription<dynamic>? _sub;
  final _controller = StreamController<SttEvent>.broadcast();

  Stream<SttEvent> get events => _controller.stream;
  bool isListening = false;
  DateTime? lastRecognitionAt;

  void startEventStream() {
    _sub ??= _events.receiveBroadcastStream().listen(
      (dynamic raw) {
        if (raw is! Map) return;
        final type = raw['type']?.toString() ?? '';
        if (!type.startsWith('stt_')) return;

        if (type == 'stt_ready') {
          isListening = true;
        } else if (type == 'stt_speech_end' ||
            type == 'stt_error' ||
            type == 'stt_result') {
          isListening = false;
        }
        if (type == 'stt_result') {
          lastRecognitionAt = DateTime.now();
        }

        _controller.add(
          SttEvent(
            type: type,
            text: raw['text']?.toString() ?? '',
            isFinal: raw['final'] == true,
            rms: (raw['rms'] as num?)?.toDouble(),
            errorMessage: raw['message']?.toString(),
          ),
        );
      },
      onError: (Object err) {
        isListening = false;
        _controller.add(
          SttEvent(type: 'stt_error', errorMessage: err.toString()),
        );
      },
    );
  }

  Future<bool> hasMicPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasMicPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestMicPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestMicPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('isSpeechRecognitionAvailable') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> startListening({
    bool continuous = false,
    String language = 'en-IN',
  }) async {
    startEventStream();
    try {
      final ok = await _channel.invokeMethod<bool>('startListening', {
            'continuous': continuous,
            'language': language,
          }) ??
          false;
      isListening = ok;
      return ok;
    } catch (e) {
      isListening = false;
      _controller.add(SttEvent(type: 'stt_error', errorMessage: e.toString()));
      return false;
    }
  }

  Future<void> stopListening() async {
    isListening = false;
    try {
      await _channel.invokeMethod('stopListening');
    } catch (_) {}
  }

  void dispose() {
    _sub?.cancel();
    _controller.close();
  }
}
