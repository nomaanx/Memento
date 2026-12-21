class SignalOsPulse {
  final int pendingApprovals;
  final int hotReplies;
  final List<int> mailboxQuotas;
  final List<int> mailboxLimits;
  final bool isOffline;
  final DateTime? lastSyncedAt;

  const SignalOsPulse({
    this.pendingApprovals = 0,
    this.hotReplies = 0,
    this.mailboxQuotas = const [0, 0, 0, 0],
    this.mailboxLimits = const [120, 120, 120, 35],
    this.isOffline = true,
    this.lastSyncedAt,
  });

  factory SignalOsPulse.fromJson(Map<String, dynamic> json) {
    final quotas = (json['mailbox_quotas'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        const [0, 0, 0, 0];
    final limits = (json['mailbox_limits'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        const [120, 120, 120, 35];
    return SignalOsPulse(
      pendingApprovals: (json['pending_approvals'] as num?)?.toInt() ?? 0,
      hotReplies: (json['hot_replies'] as num?)?.toInt() ?? 0,
      mailboxQuotas: quotas,
      mailboxLimits: limits,
      isOffline: false,
      lastSyncedAt: DateTime.now(),
    );
  }
}

class SignalOsLead {
  final String id;
  final String userId;
  final String company;
  final String? contactName;
  final String? email;
  final String source;
  final String? profileUrl;
  final int icpScore;
  final bool emailVerified;
  final String? timezone;
  final String status;
  final DateTime updatedAt;

  const SignalOsLead({
    required this.id,
    required this.userId,
    required this.company,
    this.contactName,
    this.email,
    required this.source,
    this.profileUrl,
    this.icpScore = 0,
    this.emailVerified = false,
    this.timezone,
    this.status = 'new',
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'userId': userId,
        'company': company,
        'contact_name': contactName,
        'email': email,
        'source': source,
        'profile_url': profileUrl,
        'icp_score': icpScore,
        'email_verified': emailVerified ? 1 : 0,
        'timezone': timezone,
        'status': status,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory SignalOsLead.fromMap(Map<String, Object?> map) => SignalOsLead(
        id: map['id'] as String,
        userId: map['userId'] as String,
        company: map['company'] as String,
        contactName: map['contact_name'] as String?,
        email: map['email'] as String?,
        source: map['source'] as String,
        profileUrl: map['profile_url'] as String?,
        icpScore: (map['icp_score'] as int?) ?? 0,
        emailVerified: ((map['email_verified'] as int?) ?? 0) == 1,
        timezone: map['timezone'] as String?,
        status: (map['status'] as String?) ?? 'new',
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updated_at'] as int?) ?? 0,
        ),
      );
}

class SignalOsProposal {
  final String id;
  final String userId;
  final String leadId;
  final String mailbox;
  final String subject;
  final String body;
  final DateTime? slaExpiresAt;
  final String status;
  final DateTime updatedAt;

  const SignalOsProposal({
    required this.id,
    required this.userId,
    required this.leadId,
    required this.mailbox,
    required this.subject,
    required this.body,
    this.slaExpiresAt,
    this.status = 'pending',
    required this.updatedAt,
  });

  SignalOsProposal copyWith({
    String? subject,
    String? body,
    String? status,
    DateTime? updatedAt,
  }) =>
      SignalOsProposal(
        id: id,
        userId: userId,
        leadId: leadId,
        mailbox: mailbox,
        subject: subject ?? this.subject,
        body: body ?? this.body,
        slaExpiresAt: slaExpiresAt,
        status: status ?? this.status,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'userId': userId,
        'lead_id': leadId,
        'mailbox': mailbox,
        'subject': subject,
        'body': body,
        'sla_expires_at': slaExpiresAt?.millisecondsSinceEpoch,
        'status': status,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };

  factory SignalOsProposal.fromMap(Map<String, Object?> map) => SignalOsProposal(
        id: map['id'] as String,
        userId: map['userId'] as String,
        leadId: map['lead_id'] as String,
        mailbox: map['mailbox'] as String,
        subject: map['subject'] as String,
        body: map['body'] as String,
        slaExpiresAt: map['sla_expires_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['sla_expires_at'] as int)
            : null,
        status: (map['status'] as String?) ?? 'pending',
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updated_at'] as int?) ?? 0,
        ),
      );
}
