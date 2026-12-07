import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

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

  factory Venue.fromJson(Map<String, dynamic> data) => Venue(
    data['id'] as String,
    data['name'] as String,
    data['area'] as String,
    data['type'] as String,
    data['photo'] as String,
    (data['gallery'] as List).cast<String>(),
    (data['capacity'] as num).toInt(),
    data['rate'].toString(),
    (data['reviews'] as num).toInt(),
    (data['price'] as num).toInt(),
    data['description'] as String,
  );

  String get rating => '$rate ($reviews)';
}

List<Venue> venues = [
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
    'date': date.toIso8601String().substring(0, 10),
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
  Plan(this.preferences, [this.api]);
  final SharedPreferencesAsync? preferences;
  final MonasebtyApi? api;
  static const storageKey = 'monasebty.concept.v1';
  static const plannerIdKey = 'monasebty.planner_id.v1';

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
    final preferences = SharedPreferencesAsync();
    var plannerId = await preferences.getString(plannerIdKey);
    if (plannerId == null) {
      plannerId = _newPlannerId();
      await preferences.setString(plannerIdKey, plannerId);
    }
    final plan = Plan(preferences, MonasebtyApi(plannerId));
    try {
      final stored = await plan.preferences!.getString(storageKey);
      if (stored != null) {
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
      }
    } catch (error) {
      debugPrint('Could not restore the local Monasebty plan: $error');
    }
    try {
      venues = (await plan.api!.loadVenues()).map(Venue.fromJson).toList();
      final localRequests = [...plan.requests];
      if (await preferences.getString(storageKey) != null) {
        await plan.api!.savePlanner(plan._snapshot());
        plan._applyRemote(await plan.api!.loadPlanner());
      } else {
        plan._applyRemote(await plan.api!.loadPlanner());
      }
      for (final request in localRequests) {
        if (!plan.requests.any((saved) => _sameRequest(saved, request))) {
          try {
            await plan.api!.createQuote(request.toJson());
            plan.requests.add(request);
          } catch (error) {
            debugPrint('Could not sync an offline quote request: $error');
            plan.requests.add(request);
          }
        }
      }
      await plan._persistLocal();
    } catch (error) {
      debugPrint('Planner API unavailable; using the saved local plan: $error');
    }
    return plan;
  }

  static bool _sameRequest(QuoteRequest a, QuoteRequest b) =>
      a.venueId == b.venueId &&
      a.date.year == b.date.year && a.date.month == b.date.month && a.date.day == b.date.day &&
      a.guests == b.guests && a.email == b.email && a.message == b.message;

  static String _newPlannerId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _applyRemote(Map<String, dynamic> data) {
    saved..clear()..addAll((data['saved'] as List).cast<String>());
    final storedTasks = (data['tasks'] as List).cast<bool>();
    for (var i = 0; i < tasks.length && i < storedTasks.length; i++) {
      tasks[i] = storedTasks[i];
    }
    final storedBudget = (data['budget'] as Map).map((key, value) => MapEntry(key as String, (value as num).toInt()));
    budget..clear()..addAll(storedBudget);
    final storedGroups = (data['groups'] as Map).map((key, value) => MapEntry(key as String, (value as num).toInt()));
    groups..clear()..addAll(storedGroups);
    requests
      ..clear()
      ..addAll((data['requests'] as List).map((entry) => QuoteRequest.fromJson(entry as Map<String, dynamic>)));
    date = DateTime.parse(data['date'] as String);
    notifyListeners();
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
      try {
        await api?.createQuote(request.toJson());
      } catch (error) {
        debugPrint('Quote API unavailable; saving the request on this device: $error');
      }
      requests.insert(0, request);
      if (!await _persistLocal()) {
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

  Map<String, Object?> _snapshot() => {
      'saved': saved.toList(),
      'tasks': tasks,
      'budget': budget,
      'groups': groups,
      'date': date.toIso8601String().substring(0, 10),
    };

  Future<bool> _persistLocal() async {
    try {
      await preferences?.setString(storageKey, jsonEncode({..._snapshot(), 'requests': requests.map((request) => request.toJson()).toList()}));
      return true;
    } catch (error) {
      debugPrint('Could not persist the local Monasebty plan: $error');
      return false;
    }
  }

  Future<void> _persist() async {
    await _persistLocal();
    try {
      await api?.savePlanner(_snapshot());
    } catch (error) {
      debugPrint('Planner API unavailable; changes remain saved on this device: $error');
    }
  }
}
