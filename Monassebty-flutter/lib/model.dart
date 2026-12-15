import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'calendar.dart';
import 'strings.dart' show tr;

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
    this.city,
    this.availableDates,
    this.connected,
  );

  final String id, name, area, type, photo, description;
  final String city;
  final bool connected;
  final Set<String> availableDates;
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
    data['city'] as String? ?? 'Laayoune',
    Set<String>.from(data['availableDates'] ?? []),
    data['connected'] == true,
  );

  String get rating => '$rate ($reviews)';
}

class VendorService {
  const VendorService({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.categoryDescription,
    required this.name,
    required this.description,
    this.city,
    this.price,
    this.rate,
    this.reviews,
    this.specialty,
    this.photo,
    this.gallery = const [],
  });

  final String id,
      categoryId,
      categoryName,
      categoryDescription,
      name,
      description;
  final String? city, rate, specialty, photo;
  final int? price, reviews;
  final List<String> gallery;

  String get rating => rate == null
      ? ''
      : reviews == null
      ? rate!
      : '$rate ($reviews)';
}

enum Capacity {
  any('Any', null),
  small('Up to 100', 100),
  medium('101–199', 199),
  large('200+', 200);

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
    final words =
        '${venue.name} ${venue.area} ${venue.type} ${venue.city} '
                '${tr(venue.area)} ${tr(venue.type)} ${tr(venue.city)}'
            .toLowerCase();
    return query.toLowerCase().split(RegExp(r'\s+')).every(words.contains) &&
        capacity.matches(venue.capacity) &&
        (date == null ||
            (!date!.isBefore(today) &&
                venue.availableDates.contains(dayKey(date!)))) &&
        venue.price >= minimum &&
        (maximum == null || venue.price <= maximum!);
  }).toList();
}

class QuoteRequest {
  QuoteRequest({
    this.status = 'draft',
    String? requestId,
    required this.venueId,
    required this.date,
    required this.guests,
    required this.email,
    required this.message,
  }) : requestId = requestId ?? Plan.newId();
  final String requestId;
  String status;

  final String venueId, email, message;
  final DateTime date;
  final int guests;

  Map<String, Object> toJson() => {
    'requestId': requestId,
    'venue': venueId,
    'date': date.toIso8601String().substring(0, 10),
    'guests': guests,
    'email': email,
    'message': message,
  };

  factory QuoteRequest.fromJson(Map<String, dynamic> data) => QuoteRequest(
    requestId: data['requestId'] as String? ?? data['id'] as String?,
    status: data['status'] as String? ?? 'draft',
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
      demo = data['demo'] == true,
      language = data['language'] ?? 'en',
      cities = List<String>.from(data['cities'] ?? [data['city']]),
      revision = data['revision'] ?? 0,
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
  String? accountId;
  bool demo;
  String role = 'customer';
  String get cacheKey =>
      accountId == null ? storageKey : 'monasebty.user.$accountId';
  bool get signedIn => api != null;
  String name = '', email = '';
  String language, city;
  List<String> cities;
  int revision;
  bool conflict = false,
      expired = false,
      invalidPlan = false,
      cacheError = false;
  bool _profileDirty = false;
  bool get pending =>
      _dirty || _profileDirty || requests.any((q) => q.status == 'pending');
  bool catalogOnline = false;
  List<Venue> get localVenues => venues.where((v) => v.city == city).toList();
  Future<void> get settled => _pending;

  final String country;
  List<Map<String, dynamic>> _venues, categories, checklist;
  late List<Venue> venues;
  final Set<String> saved;
  final List<bool> tasks;
  final Map<String, int> budget, groups;
  final List<QuoteRequest> requests;
  DateTime date;
  bool _dirty = false;
  bool _guestTemplatePending = false;
  Future<void> _pending = Future.value();

  Venue? venueById(String id) =>
      venues.where((item) => item.id == id).firstOrNull;
  List<VendorService> get services => [
    for (final category in categories)
      for (final listing
          in (category['listings'] as List? ?? []).cast<Map<String, dynamic>>())
        VendorService(
          id:
              listing['id'] as String? ??
              '${category['id']}-${(listing['name'] as String).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}',
          categoryId: category['id'] as String,
          categoryName: category['name'] as String,
          categoryDescription: category['description'] as String,
          name: listing['name'] as String,
          description: listing['description'] as String,
          city: listing['city'] as String?,
          price: (listing['price'] as num?)?.toInt(),
          rate: listing['rate']?.toString(),
          reviews: (listing['reviews'] as num?)?.toInt(),
          specialty: listing['specialty'] as String?,
          photo: listing['photo'] as String?,
          gallery: (listing['gallery'] as List? ?? []).cast<String>(),
        ),
  ];
  VendorService? serviceById(String id) =>
      services.where((item) => item.id == id).firstOrNull;
  List<String> get taskIds =>
      checklist.map((task) => task['id'] as String).toList();

  int get tasksDone => tasks.where((complete) => complete).length;
  int get estimatedBudget =>
      budget.values.fold(0, (total, value) => total + value);
  int get guestCount => groups.values.fold(0, (total, value) => total + value);

  static Future<Plan> load() async {
    final preferences = SharedPreferencesAsync();
    final guest = await _cached(preferences, null, null);
    guest._dirty = false;
    await guest.refreshCatalog();
    return guest;
  }

  static Future<Plan> _cached(
    SharedPreferencesAsync preferences,
    MonasebtyApi? api,
    String? id,
  ) async {
    final fallback = jsonDecode(
      await rootBundle.loadString('assets/offline.json'),
    ) as Map<String, dynamic>;
    final base = Plan.fromSnapshot(fallback, preferences, api)..accountId = id;
    if (api == null) {
      base.date = today;
      base._guestTemplatePending = true;
    }
    try {
      final stored = await preferences.getString(base.cacheKey);
      if (stored != null) {
        final data = jsonDecode(stored) as Map<String, dynamic>;
        // Old guest installs inherited Casablanca before city selection existed.
        if (id == null && data['cities'] == null) {
          data['city'] = fallback['city'];
        }
        return Plan.fromSnapshot({...fallback, ...data}, preferences, api)
          ..accountId = id
          .._dirty = data['dirty'] ?? true
          .._profileDirty = data['profileDirty'] ?? false
          .._guestTemplatePending =
              api == null && data['guestTemplatePending'] == true
          ..name = data['name'] ?? '';
      }
    } catch (error) {
      debugPrint('Could not restore the local plan.');
    }
    return base;
  }

  static Future<Plan> restore(
    SharedPreferencesAsync preferences,
    MonasebtyApi api, {
    Map<String, dynamic>? profile,
    bool discardEdits = false,
  }) async {
    final id = profile?['id'] as String?;
    final local = await _cached(preferences, api, id);
    late final Plan remote;
    try {
      remote = Plan.fromSnapshot(await api.loadSnapshot(), preferences, api)
        ..accountId = id
        ..catalogOnline = true;
    } catch (_) {
      if (profile != null) rethrow;
      return local;
    }
    if (profile != null) {
      remote.role = profile['role'] ?? 'customer';
      remote.name = profile['name'];
      remote.email = profile['email'];
      remote.city = profile['city'];
      remote.language = profile['language'];
      if (local._profileDirty) {
        remote.name = local.name;
        remote.city = local.city;
        remote.language = local.language;
        remote._profileDirty = true;
      }
      if (!remote.cities.contains(remote.city)) {
        remote.city = remote.cities.first;
      }
    }
    if (local._dirty && !discardEdits) {
      remote._mergeOfflineChanges(local);
      remote._dirty = true;
      remote.conflict = remote.revision != local.revision;
      remote.revision = local.revision;
    }
    // Only explicitly submitted requests can be retried. Legacy drafts stay private.
    for (final request in local.requests) {
      if (request.status != 'delivered' &&
          !remote.requests.any((q) => q.requestId == request.requestId)) {
        remote.requests.add(request);
      }
    }
    await remote.retry();
    return remote;
  }

  Future<Plan> signIn(Map<String, String> fields, bool register) async {
    final result = await const MonasebtyApi().authenticate({
      ...fields,
      if (register) 'city': city,
      if (register) 'language': language,
    }, register);
    return restore(
      preferences ?? SharedPreferencesAsync(),
      MonasebtyApi(result['token']),
      profile: result['profile'],
    );
  }

  Future<Plan> reload() => restore(
    preferences!,
    api!,
    discardEdits: true,
    profile: {
      'id': accountId,
      'role': role,
      'email': email,
      'name': name,
      'city': city,
      'language': language,
    },
  );

  Future<void> refreshAccount() async {
    if (!signedIn || expired) return;
    final generation = _generation;
    try {
      final profile = await api!.profile();
      // Role changes apply even when a local planner edit cannot sync.
      role = profile['role'] ?? 'customer';
      if (!_profileDirty && generation == _generation) {
        name = profile['name'];
        language = profile['language'];
        if (cities.contains(profile['city'])) city = profile['city'];
      }
      notifyListeners();
      if (role != 'customer' || pending || conflict) return;

      final remote = await api!.planner();
      if (generation != _generation || pending || conflict) return;
      final incoming = Plan.fromSnapshot({
        'city': city,
        'country': country,
        'cities': cities,
        'venues': _venues,
        'categories': categories,
        ...remote,
      });
      if (incoming.revision < revision) return;
      revision = incoming.revision;
      checklist = incoming.checklist;
      tasks
        ..clear()
        ..addAll(incoming.tasks);
      _mergeOfflineChanges(incoming);
      final remoteIds = incoming.requests.map((q) => q.requestId).toSet();
      final local = requests
          .where(
            (q) => q.status != 'delivered' && !remoteIds.contains(q.requestId),
          )
          .toList();
      requests
        ..clear()
        ..addAll(incoming.requests)
        ..addAll(local);
      await _persistLocal();
    } on ApiError catch (error) {
      if (error.code == 401) expired = true;
    } catch (_) {
      // Leave the existing snapshot intact if the response cannot be loaded.
      return;
    }
    notifyListeners();
  }

  Future<void> refreshCatalog() async {
    final source = api ?? const MonasebtyApi();
    final template = _guestTemplatePending ? _fetchGuestTemplate(source) : null;
    try {
      final data = await source.catalog();
      final incomingVenues = (data['venues'] as List)
          .cast<Map<String, dynamic>>();
      final incomingCategories = (data['categories'] as List)
          .cast<Map<String, dynamic>>();
      final incomingCities = List<String>.from(data['cities']);
      final defaultCity = data['city'] as String;
      venues = incomingVenues.map(Venue.fromJson).toList();
      _venues = incomingVenues;
      categories = incomingCategories;
      cities = incomingCities;
      demo = data['demo'] == true;
      if (!cities.contains(city)) city = defaultCity;
      catalogOnline = true;
    } catch (_) {
      catalogOnline = false;
      try {
        await source.refreshClock();
      } catch (_) {
        // Continue using the last synchronized clock, or device time on first launch.
      }
    }
    final defaults = await template;
    if (_guestTemplatePending && defaults != null) {
      try {
        final incoming = Plan.fromSnapshot({
          'city': city,
          'country': country,
          'cities': cities,
          'venues': _venues,
          'categories': categories,
          'requests': [],
          ...defaults,
        });
        checklist = incoming.checklist;
        tasks
          ..clear()
          ..addAll(incoming.tasks);
        _mergeOfflineChanges(incoming);
        _guestTemplatePending = false;
      } catch (_) {
        // Keep the offline planner if the template cannot be used.
      }
    }
    await _persistLocal();
    notifyListeners();
  }

  Future<Map<String, dynamic>?> _fetchGuestTemplate(MonasebtyApi source) async {
    try {
      return await source.plannerTemplate();
    } catch (_) {
      return null;
    }
  }

  void updateProfile({String? displayName, String? location, String? locale}) {
    name = displayName ?? name;
    city = location ?? city;
    language = locale ?? language;
    _profileDirty = signedIn;
    _commit(profileOnly: true);
  }

  void _mergeOfflineChanges(Plan local) {
    date = local.date;
    saved
      ..clear()
      ..addAll(
        local.saved.where(
          (id) => venueById(id) != null || serviceById(id) != null,
        ),
      );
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

  static String newId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void toggleSaved(Venue venue) => toggleSavedId(venue.id);

  void toggleSavedId(String id) {
    if (!saved.remove(id)) saved.add(id);
    _commit();
  }

  void addServiceToPlan(VendorService service) {
    saved.add(service.id);
    if (service.price != null) {
      budget[service.categoryName] = service.price!;
    }
    if (service.categoryId == 'photography') {
      final index = taskIds.indexOf('photographer');
      if (index >= 0) tasks[index] = true;
    }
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

  Future<bool> addRequest(QuoteRequest request, {bool send = true}) {
    _generation++;
    final save = _pending.then((_) async {
      request.status = signedIn && send ? 'pending' : 'draft';
      requests.insert(0, request);
      if (!await _persistLocal()) {
        requests.remove(request);
        return false;
      }
      if (signedIn && send) {
        await _deliver(request);
        if (request.status == 'rejected') requests.remove(request);
        await _persistLocal();
      }
      notifyListeners();
      return request.status != 'rejected';
    });
    _pending = save.then<void>((_) {});
    return save;
  }

  Future<void> _deliver(QuoteRequest request) async {
    try {
      final response = await api!.createQuote(request.toJson());
      if (response['status'] == 'delivered') request.status = 'delivered';
    } on ApiError catch (error) {
      if (error.code == 401) {
        expired = true;
      } else if (!error.temporary) {
        request.status = 'rejected';
      }
    } catch (_) {
      // Unknown transport outcome. Retain the request identifier for safe retry.
    }
  }

  void _commit({bool profileOnly = false}) {
    if (!profileOnly) _guestTemplatePending = false;
    if (!profileOnly && signedIn) _dirty = true;
    _generation++;
    // Save immediately even if an earlier network write is still in flight.
    final cached = _persistLocal();
    _pending = _pending.then((_) async {
      await cached;
      await _persist();
    });
    notifyListeners();
  }

  int _generation = 0;
  Future<void> retry() {
    _pending = _pending.then((_) async {
      for (final request in requests.where(
        (q) => q.status == 'pending' && signedIn,
      )) {
        await _deliver(request);
      }
      await _persist();
    });
    return _pending;
  }

  Map<String, Object?> _snapshot() => {
    'revision': revision,
    'saved': saved.toList(),
    'tasks': tasks.toList(),
    'taskIds': taskIds,
    'budget': {...budget},
    'groups': {...groups},
    'date': date.toIso8601String().substring(0, 10),
  };

  Future<bool> _localWrite = Future.value(true);
  Future<bool> _persistLocal() {
    _localWrite = _localWrite.then((_) => _writeCache());
    return _localWrite;
  }

  Future<bool> _writeCache() async {
    try {
      await preferences?.setString(
        cacheKey,
        jsonEncode({
          ..._snapshot(),
          'city': city,
          'cities': cities,
          'name': name,
          'language': language,
          'profileDirty': _profileDirty,
          'country': country,
          'venues': _venues,
          'categories': categories,
          'dirty': _dirty,
          if (!signedIn) 'guestTemplatePending': _guestTemplatePending,
          'checklist': checklist,
          'requests': requests
              .map((q) => {...q.toJson(), 'status': q.status})
              .toList(),
        }),
      );
      cacheError = false;
      return true;
    } catch (_) {
      cacheError = true;
      return false;
    }
  }

  Future<void> _persist() async {
    final generation = _generation;
    try {
      if (_profileDirty && signedIn) {
        await api!.editProfile({
          'name': name,
          'city': city,
          'language': language,
        });
        if (generation == _generation) _profileDirty = false;
      }
      if (_dirty && signedIn && !conflict) {
        if (date.isBefore(today)) {
          invalidPlan = true;
        } else {
          await api!.savePlanner(_snapshot());
          revision++;
          invalidPlan = false;
          if (generation == _generation) _dirty = false;
        }
      }
    } on ApiError catch (error) {
      if (error.code == 401) expired = true;
      if (error.code == 409) conflict = true;
      if (error.code == 400) invalidPlan = true;
    } catch (_) {
      // Keep unsynced changes until the next retry.
    }
    await _persistLocal();
    notifyListeners();
  }
}
