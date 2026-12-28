import 'package:flutter/material.dart';

import 'serialization.dart';

/// Lifecycle of a maid's application to a job.
enum ApplicationStatus { pending, shortlisted, hired, declined, withdrawn }

extension ApplicationStatusX on ApplicationStatus {
  String get label => switch (this) {
    ApplicationStatus.pending => 'Pending',
    ApplicationStatus.shortlisted => 'Shortlisted',
    ApplicationStatus.hired => 'Hired',
    ApplicationStatus.declined => 'Not selected',
    ApplicationStatus.withdrawn => 'Withdrawn',
  };

  /// What the maid sees at the top of her application card.
  String get maidMessage => switch (this) {
    ApplicationStatus.pending => 'Waiting for the employer to review',
    ApplicationStatus.shortlisted => 'You have been shortlisted',
    ApplicationStatus.hired => 'You got the job!',
    ApplicationStatus.declined => 'The employer chose someone else',
    ApplicationStatus.withdrawn => 'You withdrew this application',
  };

  Color get color => switch (this) {
    ApplicationStatus.pending => const Color(0xFFB07A00),
    ApplicationStatus.shortlisted => const Color(0xFF2B5BC4),
    ApplicationStatus.hired => const Color(0xFF2C7A70),
    ApplicationStatus.declined => const Color(0xFFD64545),
    ApplicationStatus.withdrawn => const Color(0xFF6B7C78),
  };

  IconData get icon => switch (this) {
    ApplicationStatus.pending => Icons.hourglass_top_rounded,
    ApplicationStatus.shortlisted => Icons.star_rounded,
    ApplicationStatus.hired => Icons.verified_rounded,
    ApplicationStatus.declined => Icons.cancel_rounded,
    ApplicationStatus.withdrawn => Icons.undo_rounded,
  };
}

class JobApplication {
  JobApplication({
    required this.id,
    required this.jobId,
    required this.maidId,
    required this.employerId,
    required this.message,
    required this.appliedAt,
    this.proposedRate,
    this.status = ApplicationStatus.pending,
  });

  final String id;
  final String jobId;
  final String maidId;

  /// Owner of the job, copied here so employers can query their applicants.
  final String employerId;
  String message;
  final DateTime appliedAt;
  double? proposedRate;
  ApplicationStatus status;

  Map<String, dynamic> toMap() => {
    'jobId': jobId,
    'maidId': maidId,
    'employerId': employerId,
    'message': message,
    'appliedAt': toTimestamp(appliedAt),
    'proposedRate': proposedRate,
    'status': status.name,
  };

  factory JobApplication.fromMap(String id, Map<String, dynamic> m) =>
      JobApplication(
        id: id,
        jobId: m['jobId'] as String? ?? '',
        maidId: m['maidId'] as String? ?? '',
        employerId: m['employerId'] as String? ?? '',
        message: m['message'] as String? ?? '',
        appliedAt: fromTimestamp(m['appliedAt']) ?? DateTime.now(),
        proposedRate: (m['proposedRate'] as num?)?.toDouble(),
        status: enumByName(
          ApplicationStatus.values,
          m['status'],
          ApplicationStatus.pending,
        ),
      );

  String get appliedLabel {
    final diff = DateTime.now().difference(appliedAt);
    if (diff.inHours < 1) return 'Applied ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Applied ${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Applied yesterday';
    return 'Applied ${diff.inDays}d ago';
  }
}
