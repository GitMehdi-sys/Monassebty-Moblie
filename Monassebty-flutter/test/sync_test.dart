import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monasebty/api.dart';
import 'package:monasebty/model.dart';
import 'package:monasebty/calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Memory extends Fake implements SharedPreferencesAsync {
  final storage = <String, String>{};

  @override
  Future<String?> getString(String key) async => storage[key];

  @override
  Future<void> setString(String key, String value) async {
    storage[key] = value;
  }
}

class _Api extends Fake implements MonasebtyApi {
  _Api(this.data);
  final Map<String, dynamic> data;
  bool offline = false;
  int? failure;
  final attempts = <String>[];
  @override
  Future<Map<String, dynamic>> createQuote(Map<String, Object> quote) async {
    attempts.add(quote['requestId'] as String);
    if (failure != null) throw ApiError(failure!);
    return {...quote, 'status': 'delivered'};
  }

  final writes = <Map<String, Object?>>[];

  @override
  Future<Map<String, dynamic>> loadSnapshot() async {
    if (offline) throw StateError('Offline');
    return data;
  }

  @override
  Future<void> savePlanner(Map<String, Object?> snapshot) async {
    if (failure != null) throw ApiError(failure!);
    writes.add(snapshot);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Api api;
  late _Memory memory;
  setUp(() async {
    api = _Api(
      jsonDecode(await rootBundle.loadString('assets/offline.json'))
          as Map<String, dynamic>,
    );
    api.data['date'] = dayKey(today);
    memory = _Memory();
  });

  test(
    'clean snapshots follow remote changes and retain the catalog offline',
    () async {
      await Plan.restore(memory, api);
      api.data['budget'] = {'Music': 12000};
      api.data['groups'] = {'Neighbours': 25};
      api.data['categories'] = [
        {'id': 'dj', 'name': 'DJ', 'description': 'Sound'},
      ];
      api.data['venues'] = [];
      final updated = await Plan.restore(memory, api);
      expect(updated.estimatedBudget, 12000);
      expect(api.writes, isEmpty);
      api.offline = true;
      final cached = await Plan.restore(memory, api);
      expect(cached.guestCount, 25);
      expect(cached.categories.single['name'], 'DJ');
      expect(cached.venues, isEmpty);
    },
  );

  test(
    'unsynced edits follow stable task IDs and omit retired venues',
    () async {
      memory.storage[Plan.storageKey] = jsonEncode({
        ...api.data,
        'dirty': true,
        'tasks': [false, true, false, false],
      });
      api.data['checklist'] = [
        {'id': 'music', 'title': 'Book DJ', 'subtitle': ''},
        {'id': 'venue', 'title': 'Book venue', 'subtitle': ''},
        {'id': 'date', 'title': 'Pick a day', 'subtitle': ''},
      ];
      api.data['tasks'] = [true, false, true];
      api.data['venues'] = [];
      final plan = await Plan.restore(memory, api);
      expect(plan.tasks, [true, true, false]);
      expect(api.writes.single['taskIds'], ['music', 'venue', 'date']);
      expect(api.writes.single['saved'], isEmpty);
      expect(jsonDecode(memory.storage[Plan.storageKey]!)['dirty'], false);
    },
  );
  QuoteRequest quote() => QuoteRequest(
    venueId: 'riad',
    date: today,
    guests: 100,
    email: 'test@example.com',
    message: 'مرحبا',
  );
  test('rejections do not appear as saved or retry forever', () async {
    final plan = await Plan.restore(memory, api);
    api.failure = 400;
    expect(await plan.addRequest(quote()), false);
    expect(plan.requests, isEmpty);
    await plan.retry();
    expect(api.attempts.length, 1);
  });
  test(
    'offline requests retry with the same ID, but private drafts never send',
    () async {
      final plan = await Plan.restore(memory, api);
      api.failure = 503;
      final pending = quote();
      expect(await plan.addRequest(pending), true);
      expect(pending.status, 'pending');
      expect(await plan.addRequest(quote(), send: false), true);
      api.failure = null;
      final restored = await Plan.restore(memory, api);
      expect(api.attempts, [pending.requestId, pending.requestId]);
      expect(
        restored.requests.map((q) => q.status),
        containsAll(['draft', 'delivered']),
      );
      expect(restored.pending, false);
    },
  );
  test('unsynced changes cannot overwrite a newer server revision', () async {
    final plan = await Plan.restore(memory, api);
    api.failure = 503;
    plan.setEstimate('Venue', 7000);
    await plan.settled;
    expect(plan.pending, true);
    api.failure = null;
    api.data['revision'] = 1;
    final conflict = await Plan.restore(memory, api);
    expect(conflict.conflict, true);
    expect(conflict.budget['Venue'], 7000);
    expect(api.writes, isEmpty);
    final reloaded = await Plan.restore(memory, api, discardEdits: true);
    expect(reloaded.conflict, false);
    expect(reloaded.budget['Venue'], 30000);
  });
  test('account caches are isolated and exclude login credentials', () async {
    final profile = {
      'id': 'one',
      'email': 'one@example.com',
      'city': 'Rabat',
      'name': 'Nadia',
      'language': 'fr',
    };
    final plan = await Plan.restore(memory, api, profile: profile);
    await plan.addRequest(quote(), send: false);
    final other = await Plan.restore(
      memory,
      api,
      profile: {...profile, 'id': 'two'},
    );
    expect(other.requests, isEmpty);
    expect(other.cacheKey, isNot(plan.cacheKey));
    expect(memory.storage[plan.cacheKey], isNot(contains('password')));
    expect(memory.storage[plan.cacheKey], isNot(contains('token')));
  });
}
