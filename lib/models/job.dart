import 'package:flutter/material.dart';

/// Service categories shown on the home grid and used to filter job search.
enum JobCategory {
  cleaning,
  cooking,
  childcare,
  elderlyCare,
  laundry,
  gardening,
}

extension JobCategoryX on JobCategory {
  String get label => switch (this) {
    JobCategory.cleaning => 'Cleaning',
    JobCategory.cooking => 'Cooking',
    JobCategory.childcare => 'Childcare',
    JobCategory.elderlyCare => 'Elderly Care',
    JobCategory.laundry => 'Laundry',
    JobCategory.gardening => 'Gardening',
  };

  IconData get icon => switch (this) {
    JobCategory.cleaning => Icons.cleaning_services_rounded,
    JobCategory.cooking => Icons.restaurant_rounded,
    JobCategory.childcare => Icons.child_friendly_rounded,
    JobCategory.elderlyCare => Icons.elderly_rounded,
    JobCategory.laundry => Icons.local_laundry_service_rounded,
    JobCategory.gardening => Icons.grass_rounded,
  };

  /// Each category gets its own gradient so cards stay distinguishable
  /// without shipping image assets.
  List<Color> get gradient => switch (this) {
    JobCategory.cleaning => const [Color(0xFF2C7A70), Color(0xFF15463F)],
    JobCategory.cooking => const [Color(0xFFE08A3C), Color(0xFFB85C1F)],
    JobCategory.childcare => const [Color(0xFF5B8DEF), Color(0xFF2B5BC4)],
    JobCategory.elderlyCare => const [Color(0xFF8E7CC3), Color(0xFF5C4B9E)],
    JobCategory.laundry => const [Color(0xFF3FA7A0), Color(0xFF1F6F6A)],
    JobCategory.gardening => const [Color(0xFF6BA84F), Color(0xFF3F7230)],
  };
}

/// How the employer pays for the job.
enum PayType { hourly, daily, monthly, fixed }

extension PayTypeX on PayType {
  String get label => switch (this) {
    PayType.hourly => 'per hour',
    PayType.daily => 'per day',
    PayType.monthly => 'per month',
    PayType.fixed => 'fixed price',
  };

  String get shortLabel => switch (this) {
    PayType.hourly => '/hr',
    PayType.daily => '/day',
    PayType.monthly => '/mo',
    PayType.fixed => ' total',
  };
}

enum JobStatus { open, filled, closed }

extension JobStatusX on JobStatus {
  String get label => switch (this) {
    JobStatus.open => 'Open',
    JobStatus.filled => 'Filled',
    JobStatus.closed => 'Closed',
  };

  Color get color => switch (this) {
    JobStatus.open => const Color(0xFF2C7A70),
    JobStatus.filled => const Color(0xFF2B5BC4),
    JobStatus.closed => const Color(0xFF6B7C78),
  };
}

/// A job posted by an employer that maids can apply to.
class Job {
  Job({
    required this.id,
    required this.employerId,
    required this.title,
    required this.category,
    required this.description,
    required this.city,
    required this.area,
    required this.pay,
    required this.payType,
    required this.schedule,
    required this.postedAt,
    this.startDate,
    this.requiredSkills = const <String>[],
    this.liveIn = false,
    this.status = JobStatus.open,
    this.hiredMaidId,
  });

  final String id;
  final String employerId;
  String title;
  JobCategory category;
  String description;
  String city;
  String area;
  double pay;
  PayType payType;
  String schedule;
  final DateTime postedAt;
  DateTime? startDate;
  List<String> requiredSkills;
  bool liveIn;
  JobStatus status;
  String? hiredMaidId;

  String get location => area.isEmpty ? city : '$area, $city';

  String get payLabel =>
      '\$${pay.toStringAsFixed(pay % 1 == 0 ? 0 : 2)}${payType.shortLabel}';

  String get postedLabel {
    final diff = DateTime.now().difference(postedAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${(diff.inDays / 7).floor()}w ago';
  }
}
