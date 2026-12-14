import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monasebty/api.dart';
import 'package:monasebty/model.dart';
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
  final writes = <Map<String, Object?>>[];

  @override
  Future<Map<String, dynamic>> loadSnapshot() async {
    if (offline) throw StateError('Offline');
    return data;
  }

  @override
  Future<void> savePlanner(Map<String, Object?> snapshot) async {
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
}
