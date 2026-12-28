import 'package:cloud_firestore/cloud_firestore.dart';

/// Small helpers shared by the models' `toMap` / `fromMap`.

Timestamp? toTimestamp(DateTime? date) =>
    date == null ? null : Timestamp.fromDate(date);

DateTime? fromTimestamp(Object? value) => switch (value) {
  Timestamp t => t.toDate(),
  DateTime d => d,
  _ => null,
};

List<String> stringList(Object? value) =>
    value is List ? value.map((e) => e.toString()).toList() : <String>[];

/// Reads an enum stored by its `name`, falling back when it is unknown.
T enumByName<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
