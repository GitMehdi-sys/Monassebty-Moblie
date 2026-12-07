import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Venue {
  const Venue(
    this.id,
    this.name,
    this.area,
    this.type,
    this.photo,
    this.gallery,
    this.capacity,
    this.rate,
    this.reviews,
    this.price,
    this.description,
  );

  final String id, name, area, type, photo, description;
  final List<String> gallery;
  final int capacity, reviews, price;
  final String rate;

  String get rating => '$rate ($reviews)';
}

const venues = [
  Venue(
    'riad',
    'Riad Les Orangers',
    'Casablanca',
    'Garden riad',
    'garden',
    ['dinner', 'garden', 'florals'],
    180,
    '4.9',
    32,
    18000,
    'A leafy courtyard with indoor dining and a late-night dance floor.',
  ),
  Venue(
    'terrace',
    'Terrasse Atlantique',
    'Ain Diab',
    'Oceanfront terrace',
    'terrace',
    ['garden', 'terrace', 'florals'],
    240,
    '4.8',
    21,
    24000,
    'An open-air terrace with Atlantic views and a covered dining pavilion.',
  ),
];

enum Capacity {
  any('Any', null),
  small('Up to 100', 100),
  medium('101–200', 200),
  large('200+', 201);

  const Capacity(this.label, this.guests);
  final String label;
  final int? guests;

  bool matches(int capacity) => switch (this) {
    any => true,
    small => capacity <= guests!,
    medium => capacity > 100 && capacity <= guests!,
    large => capacity >= guests!,
  };
}

class VenueFilters {
  const VenueFilters({
    this.date,
    this.capacity = Capacity.any,
    this.minimum = 0,
    this.maximum,
  });

  final DateTime? date;
  final Capacity capacity;
  final int minimum;
  final int? maximum;

  List<Venue> results(String query) => venues.where((venue) {
    final words = '${venue.name} ${venue.area} ${venue.type} Casablanca'
        .toLowerCase();
    return query.toLowerCase().split(RegExp(r'\s+')).every(words.contains) &&
        capacity.matches(venue.capacity) &&
        venue.price >= minimum &&
        (maximum == null || venue.price <= maximum!);
  }).toList();
}

class QuoteRequest {
  const QuoteRequest({
    required this.venueId,
    required this.date,
    required this.guests,
    required this.email,
    required this.message,
  });

  final String venueId, email, message;
  final DateTime date;
  final int guests;

  Venue get venue => venues.firstWhere((venue) => venue.id == venueId);

  Map<String, Object> toJson() => {
    'venue': venueId,
    'date': date.toIso8601String(),
    'guests': guests,
    'email': email,
    'message': message,
  };

  factory QuoteRequest.fromJson(Map<String, dynamic> data) => QuoteRequest(
    venueId: data['venue'] as String,
    date: DateTime.parse(data['date'] as String),
    guests: data['guests'] as int,
    email: data['email'] as String,
    message: data['message'] as String,
  );
}

class Plan extends ChangeNotifier {
  Plan(this.preferences);
  final SharedPreferencesAsync? preferences;
  static const storageKey = 'monasebty.concept.v1';

  final saved = <String>{'riad'};
  final tasks = <bool>[true, false, false, false];
  final budget = <String, int>{
    'Venue': 30000,
    'Catering': 35000,
    'Photography': 10000,
  };
  final groups = <String, int>{'Family': 80, 'Friends': 50, 'Other guests': 20};
  final requests = <QuoteRequest>[];
  DateTime date = DateTime(2027, 5, 17);
  Future<void> _pending = Future.value();

  int get tasksDone => tasks.where((complete) => complete).length;
  int get estimatedBudget =>
      budget.values.fold(0, (total, value) => total + value);
  int get guestCount => groups.values.fold(0, (total, value) => total + value);

  static Future<Plan> load() async {
    final plan = Plan(SharedPreferencesAsync());
    try {
      final stored = await plan.preferences!.getString(storageKey);
      if (stored == null) return plan;
      final data = jsonDecode(stored) as Map<String, dynamic>;
      final savedIds = (data['saved'] as List).cast<String>();
      final storedTasks = (data['tasks'] as List).cast<bool>();
      final storedBudget = (data['budget'] as Map).cast<String, int>();
      final storedGroups = (data['groups'] as Map).cast<String, int>();
      final storedRequests = (data['requests'] as List)
          .map((entry) => QuoteRequest.fromJson(entry as Map<String, dynamic>))
          .toList();
      final storedDate = DateTime.parse(data['date'] as String);
      plan.saved
        ..clear()
        ..addAll(savedIds.where((id) => venues.any((venue) => venue.id == id)));
      for (var i = 0; i < plan.tasks.length && i < storedTasks.length; i++) {
        plan.tasks[i] = storedTasks[i];
      }
      for (final key in plan.budget.keys.toList()) {
        plan.budget[key] = storedBudget[key] ?? plan.budget[key]!;
      }
      for (final key in plan.groups.keys.toList()) {
        plan.groups[key] = storedGroups[key] ?? plan.groups[key]!;
      }
      plan.requests.addAll(
        storedRequests.where(
          (request) => venues.any((venue) => venue.id == request.venueId),
        ),
      );
      plan.date = storedDate;
    } catch (error) {
      debugPrint('Could not restore the local Monasebty plan: $error');
    }
    return plan;
  }

  void toggleSaved(Venue venue) {
    if (!saved.remove(venue.id)) saved.add(venue.id);
    _commit();
  }

  void toggleTask(int index) {
    tasks[index] = !tasks[index];
    _commit();
  }

  void setDate(DateTime value) {
    date = value;
    tasks[0] = true;
    _commit();
  }

  void setEstimate(String category, int value) {
    budget[category] = value;
    _commit();
  }

  void setGuestCount(String group, int value) {
    groups[group] = value;
    _commit();
  }

  Future<bool> addRequest(QuoteRequest request) {
    final save = _pending.then((_) async {
      requests.insert(0, request);
      if (!await _persist()) {
        requests.remove(request);
        return false;
      }
      notifyListeners();
      return true;
    });
    _pending = save.then<void>((_) {});
    return save;
  }

  void _commit() {
    _pending = _pending.then((_) async {
      await _persist();
    });
    notifyListeners();
  }

  Future<bool> _persist() async {
    final snapshot = jsonEncode({
      'saved': saved.toList(),
      'tasks': tasks,
      'budget': budget,
      'groups': groups,
      'requests': requests.map((request) => request.toJson()).toList(),
      'date': date.toIso8601String(),
    });
    try {
      await preferences?.setString(storageKey, snapshot);
      return true;
    } catch (error) {
      debugPrint('Could not persist the local Monasebty plan: $error');
      return false;
    }
  }
}
