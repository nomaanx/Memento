class CapturedLogDraft {
  final String type; // task | revenue | decision | note | gate_proof
  final String roleTag; // CEO | Founder | Marketer | Engineer | System Designer | BDE
  final String title;
  final double? amount;

  const CapturedLogDraft({
    required this.type,
    required this.roleTag,
    required this.title,
    this.amount,
  });
}

class VoiceCaptureService {
  VoiceCaptureService._();

  /// Deterministic offline transcript parser so quick capture works with zero latency.
  static CapturedLogDraft parseOffline(String transcript) {
    final text = transcript.trim();
    final lower = text.toLowerCase();

    String type = 'task';
    if (lower.contains('revenue') ||
        lower.contains('paid') ||
        lower.contains('closed deal') ||
        lower.contains('invoice')) {
      type = 'revenue';
    } else if (lower.contains('decide') ||
        lower.contains('decision') ||
        lower.contains('pre-mortem')) {
      type = 'decision';
    } else if (lower.contains('note') || lower.contains('idea')) {
      type = 'note';
    } else if (lower.contains('proof') || lower.contains('shipped')) {
      type = 'gate_proof';
    }

    String roleTag = 'CEO';
    if (lower.contains('pr ') ||
        lower.contains('bug') ||
        lower.contains('deploy') ||
        lower.contains('flutter') ||
        lower.contains('commit')) {
      roleTag = 'Engineer';
    } else if (lower.contains('lead') ||
        lower.contains('outreach') ||
        lower.contains('client') ||
        lower.contains('proposal')) {
      roleTag = 'BDE';
    } else if (lower.contains('post') ||
        lower.contains('campaign') ||
        lower.contains('marketing')) {
      roleTag = 'Marketer';
    }

    double? amount;
    final numMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(text);
    if (type == 'revenue' && numMatch != null) {
      amount = double.tryParse(numMatch.group(1)!);
    }

    return CapturedLogDraft(
      type: type,
      roleTag: roleTag,
      title: text,
      amount: amount,
    );
  }
}
