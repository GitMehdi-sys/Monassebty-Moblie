import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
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

  List<Venue> results(String query, List<Venue> venues) => venues.where((
    venue,
  ) {
    final words = '${venue.name} ${venue.area} ${venue.type}'.toLowerCase();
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
  Plan.fromSnapshot(Map<String, dynamic> data, [this.preferences, this.api])
    : city = data['city'] as String,
      country = data['country'] as String,
      _venues = (data['venues'] as List).cast<Map<String, dynamic>>(),
      categories = (data['categories'] as List).cast<Map<String, dynamic>>(),
      checklist = (data['checklist'] as List).cast<Map<String, dynamic>>(),
      saved = (data['saved'] as List).cast<String>().toSet(),
      tasks = List<bool>.from(data['tasks'] as List),
      budget = Map<String, int>.from(data['budget'] as Map),
      groups = Map<String, int>.from(data['groups'] as Map),
      date = DateTime.parse(data['date'] as String),
      requests = (data['requests'] as List)
          .cast<Map<String, dynamic>>()
          .map(QuoteRequest.fromJson)
          .toList() {
    if (tasks.isEmpty || tasks.length != checklist.length) {
      throw const FormatException('Invalid checklist');
    }
    venues = _venues.map(Venue.fromJson).toList();
  }

  final SharedPreferencesAsync? preferences;
  final MonasebtyApi? api;
  static const storageKey = 'monasebty.concept.v1';
  static const plannerIdKey = 'monasebty.planner_id.v1';

  final String city, country;
  final List<Map<String, dynamic>> _venues, categories, checklist;
  late final List<Venue> venues;
  final Set<String> saved;
  final List<bool> tasks;
  final Map<String, int> budget, groups;
  final List<QuoteRequest> requests;
  DateTime date;
  bool _dirty = false;
  Future<void> _pending = Future.value();

  Venue? venueById(String id) =>
      venues.where((item) => item.id == id).firstOrNull;
  List<String> get taskIds =>
      checklist.map((task) => task['id'] as String).toList();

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
    return restore(preferences, MonasebtyApi(plannerId));
  }

  static Future<Plan> restore(
    SharedPreferencesAsync preferences,
    MonasebtyApi api,
  ) async {
    final fallback = jsonDecode(
      await rootBundle.loadString('assets/offline.json'),
    ) as Map<String, dynamic>;
    var local = Plan.fromSnapshot(fallback, preferences, api);
    try {
      final stored = await preferences.getString(storageKey);
      if (stored != null) {
        final data = jsonDecode(stored) as Map<String, dynamic>;
        // Older snapshots only contain the user's planner fields.
        local = Plan.fromSnapshot({...fallback, ...data}, preferences, api);
        local._dirty = data['dirty'] as bool? ?? true;
      }
    } catch (error) {
      debugPrint('Could not restore local plan: $error');
    }

    try {
      final remote = Plan.fromSnapshot(
        await api.loadSnapshot(),
        preferences,
        api,
      );
      if (local._dirty) {
        remote._mergeOfflineChanges(local);
      }
      for (final request in local.requests) {
        if (!remote.requests.any((saved) => _sameRequest(saved, request))) {
          try {
            await api.createQuote(request.toJson());
          } catch (error) {
            debugPrint('Could not sync an offline quote request: $error');
          }
          remote.requests.add(request);
        }
      }
      if (local._dirty) {
        await remote._persist();
      } else {
        await remote._persistLocal();
      }
      return remote;
    } catch (error) {
      debugPrint('Planner API unavailable; using the saved local plan: $error');
      return local;
    }
  }

  void _mergeOfflineChanges(Plan local) {
    date = local.date;
    saved
      ..clear()
      ..addAll(local.saved.where((id) => venueById(id) != null));
    final completion = Map.fromIterables(local.taskIds, local.tasks);
    for (final (index, id) in taskIds.indexed) {
      tasks[index] = completion[id] ?? tasks[index];
    }
    budget
      ..clear()
      ..addAll(local.budget);
    groups
      ..clear()
      ..addAll(local.groups);
  }

  static bool _sameRequest(QuoteRequest a, QuoteRequest b) =>
      a.venueId == b.venueId &&
      a.date.year == b.date.year &&
      a.date.month == b.date.month &&
      a.date.day == b.date.day &&
      a.guests == b.guests &&
      a.email == b.email &&
      a.message == b.message;

  static String _newPlannerId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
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
    final index = taskIds.indexOf('date');
    if (index >= 0) tasks[index] = true;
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
        debugPrint(
          'Quote API unavailable; saving the request on this device: $error',
        );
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
    'taskIds': taskIds,
    'budget': budget,
    'groups': groups,
    'date': date.toIso8601String().substring(0, 10),
  };

  Future<bool> _persistLocal() async {
    try {
      await preferences?.setString(
        storageKey,
        jsonEncode({
          ..._snapshot(),
          'city': city,
          'country': country,
          'venues': _venues,
          'categories': categories,
          'dirty': _dirty,
          'checklist': checklist,
          'requests': requests.map((request) => request.toJson()).toList(),
        }),
      );
      return true;
    } catch (error) {
      debugPrint('Could not persist the local Monasebty plan: $error');
      return false;
    }
  }

  Future<void> _persist() async {
    _dirty = true;
    await _persistLocal();
    try {
      await api?.savePlanner(_snapshot());
      _dirty = false;
      await _persistLocal();
    } catch (error) {
      debugPrint(
        'Planner API unavailable; changes remain saved on this device: $error',
      );
    }
  }
}
