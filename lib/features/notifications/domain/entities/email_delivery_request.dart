enum EmailDeliveryStatus {
  queued,
  processing,
  sent,
  failed,
  unconfigured,
}

class EmailDeliveryRequest {
  final String id;
  final String to;
  final String subject;
  final String textBody;
  final String htmlBody;
  final String templateName;
  final EmailDeliveryStatus status;
  final String? errorMessage;
  final DateTime createdAt;
  final Map<String, dynamic> metadata;

  const EmailDeliveryRequest({
    required this.id,
    required this.to,
    required this.subject,
    required this.textBody,
    required this.htmlBody,
    required this.templateName,
    this.status = EmailDeliveryStatus.queued,
    this.errorMessage,
    required this.createdAt,
    this.metadata = const {},
  });

  Map<String, dynamic> toFirestoreDocument(String userId) => {
        'to': to,
        'userId': userId,
        'message': {
          'subject': subject,
          'text': textBody,
          'html': htmlBody,
        },
        'template': templateName,
        'status': status.name,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'metadata': metadata,
      };

  factory EmailDeliveryRequest.fromFirestore(String id, Map<String, dynamic> data) {
    EmailDeliveryStatus status = EmailDeliveryStatus.queued;
    String? error;

    // Trigger Email extension writes back a 'delivery' object
    if (data['delivery'] is Map) {
      final delivery = data['delivery'] as Map;
      final state = delivery['state']?.toString().toUpperCase();
      if (state == 'SUCCESS') {
        status = EmailDeliveryStatus.sent;
      } else if (state == 'ERROR') {
        status = EmailDeliveryStatus.failed;
        error = delivery['error']?.toString();
      } else if (state == 'PROCESSING') {
        status = EmailDeliveryStatus.processing;
      }
    } else if (data['status'] is String) {
      for (final s in EmailDeliveryStatus.values) {
        if (s.name == data['status']) {
          status = s;
          break;
        }
      }
    }

    final message = data['message'] is Map ? data['message'] as Map : {};

    return EmailDeliveryRequest(
      id: id,
      to: data['to'] as String? ?? '',
      subject: message['subject'] as String? ?? '',
      textBody: message['text'] as String? ?? '',
      htmlBody: message['html'] as String? ?? '',
      templateName: data['template'] as String? ?? 'general',
      status: status,
      errorMessage: error ?? data['errorMessage'] as String?,
      createdAt: data['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int)
          : DateTime.now(),
      metadata: data['metadata'] is Map
          ? Map<String, dynamic>.from(data['metadata'] as Map)
          : {},
    );
  }
}
