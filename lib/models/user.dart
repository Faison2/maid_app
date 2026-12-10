import 'package:flutter/material.dart';

/// Who is using the app. Drives the whole navigation tree after login.
enum UserRole { maid, employer }

extension UserRoleX on UserRole {
  String get label => this == UserRole.maid ? 'Maid' : 'Employer';

  String get blurb => this == UserRole.maid
      ? 'Find cleaning jobs near you'
      : 'Hire trusted home help';

  IconData get icon => this == UserRole.maid
      ? Icons.cleaning_services_rounded
      : Icons.home_work_rounded;
}

/// A single account. Maid-only and employer-only fields live side by side so
/// the store stays simple; each screen reads the ones it needs.
class AppUser {
  AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
    this.password = '',
    this.bio = '',
    this.skills = const <String>[],
    this.languages = const <String>[],
    this.experienceYears = 0,
    this.hourlyRate = 0,
    this.availability = const <String>[],
    this.rating = 0,
    this.reviewCount = 0,
    this.verified = false,
    this.completedJobs = 0,
    this.householdType = '',
    this.memberSince,
  });

  final String id;
  final UserRole role;
  String name;
  String email;
  String phone;
  String city;
  String password;

  // --- Maid profile ---
  String bio;
  List<String> skills;
  List<String> languages;
  int experienceYears;
  double hourlyRate;
  List<String> availability;
  double rating;
  int reviewCount;
  bool verified;
  int completedJobs;

  // --- Employer profile ---
  String householdType;

  DateTime? memberSince;

  bool get isMaid => role == UserRole.maid;

  /// "RF" style fallback used wherever an avatar image would go.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  String get experienceLabel => experienceYears <= 0
      ? 'New to the platform'
      : '$experienceYears ${experienceYears == 1 ? 'year' : 'years'} experience';

  /// Duplicates this user, optionally under a new id.
  AppUser copy({String? id}) => AppUser(
    id: id ?? this.id,
    role: role,
    name: name,
    email: email,
    phone: phone,
    city: city,
    password: password,
    bio: bio,
    skills: List<String>.from(skills),
    languages: List<String>.from(languages),
    experienceYears: experienceYears,
    hourlyRate: hourlyRate,
    availability: List<String>.from(availability),
    rating: rating,
    reviewCount: reviewCount,
    verified: verified,
    completedJobs: completedJobs,
    householdType: householdType,
    memberSince: memberSince,
  );
}
