import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/kitchen_models.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Async state wrapper
// ─────────────────────────────────────────────────────────────────────────────

sealed class Async<T> {
  const Async();
}

class AsyncIdle<T> extends Async<T> {
  const AsyncIdle();
}

class AsyncLoading<T> extends Async<T> {
  const AsyncLoading();
}

class AsyncData<T> extends Async<T> {
  final T value;
  const AsyncData(this.value);
}

class AsyncError<T> extends Async<T> {
  final String message;
  const AsyncError(this.message);
}

// ─────────────────────────────────────────────────────────────────────────────
// KitchenOS central state store
// ─────────────────────────────────────────────────────────────────────────────

class KitchenStore extends ChangeNotifier {
  final KAuthService auth;
  final KApiClient   api;

  // ── App-level ─────────────────────────────────────────────────────────────
  bool _bootDone     = false;
  bool _darkMode     = true;
  String _userName   = '';
  String _userEmail  = '';

  bool   get bootDone   => _bootDone;
  bool   get darkMode   => _darkMode;
  String get userName   => _userName;
  String get userEmail  => _userEmail;

  // ── Device ────────────────────────────────────────────────────────────────
  Async<List<KDevice>> _devices = const AsyncIdle();
  String? _activeDeviceId;

  Async<List<KDevice>> get devicesAsync => _devices;
  String? get activeDeviceId => _activeDeviceId;
  KDevice? get activeDevice {
    if (_devices case AsyncData(value: final list)) {
      if (list.isEmpty) return null;
      return list.firstWhere((d) => d.id == _activeDeviceId,
          orElse: () => list.first);
    }
    return null;
  }

  // ── Live reading ──────────────────────────────────────────────────────────
  KLiveReading? _liveReading;
  KLiveReading? get liveReading => _liveReading;
  StreamSubscription<KLiveReading>? _liveReadingSub;

  // ── Inventory (materials) ─────────────────────────────────────────────────
  Async<List<KMaterialStock>> _inventory = const AsyncIdle();
  Async<List<KMaterialStock>> get inventoryAsync => _inventory;

  // ── Activity feed ─────────────────────────────────────────────────────────
  Async<List<KEvent>> _activity = const AsyncIdle();
  Async<List<KEvent>> get activityAsync => _activity;

  // ── Consumption analytics ─────────────────────────────────────────────────
  Async<List<KConsumptionSummary>> _consumption = const AsyncIdle();
  List<KTimePoint> _consumptionHistory = [];
  Async<List<KConsumptionSummary>> get consumptionAsync => _consumption;
  List<KTimePoint> get consumptionHistory => _consumptionHistory;

  // ── Predictions ───────────────────────────────────────────────────────────
  Async<List<KPrediction>> _predictions = const AsyncIdle();
  Async<List<KPrediction>> get predictionsAsync => _predictions;

  // ── Shopping list ─────────────────────────────────────────────────────────
  Async<List<KShoppingItem>> _shopping = const AsyncIdle();
  Async<List<KShoppingItem>> get shoppingAsync => _shopping;

  // ── Kitchen score ─────────────────────────────────────────────────────────
  Async<KKitchenScore> _score = const AsyncIdle();
  Async<KKitchenScore> get scoreAsync => _score;

  // ── Notifications ─────────────────────────────────────────────────────────
  final List<KNotification> _notifications = [];
  List<KNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.length;

  // ── Constructor ───────────────────────────────────────────────────────────
  KitchenStore({required this.auth, required this.api}) {
    // Subscribe to live WebSocket readings
    _liveReadingSub = api.liveReadings.listen((reading) {
      _liveReading = reading;
      notifyListeners();
      
      // Mutate inventory locally for all events (even small updates) to avoid polling
      if (_inventory case AsyncData(value: final list)) {
        final updatedList = list.map((item) {
          if (item.name == reading.material) {
            final currentWeight = (reading.weights.isNotEmpty ? reading.weights.first : item.currentGrams) ?? item.currentGrams;
            final amount = (reading.amount ?? 0).abs();
            final isConsumption = reading.type == 'consumption';
            
            final usedToday = isConsumption ? item.usedTodayGrams + amount : item.usedTodayGrams;
            final usedWeek = isConsumption ? item.usedThisWeekGrams + amount : item.usedThisWeekGrams;
            
            return item.copyWith(
              currentGrams: currentWeight,
              usedTodayGrams: usedToday,
              usedThisWeekGrams: usedWeek,
              stockPercent: item.capacityGrams > 0 ? (currentWeight / item.capacityGrams * 100).clamp(0, 100) : 0,
              weeklyUsedPercent: item.weeklyLimitGrams > 0 ? (usedWeek / item.weeklyLimitGrams * 100).clamp(0, 100) : 0,
              weeklyLimitBreached: item.weeklyLimitGrams > 0 && usedWeek > item.weeklyLimitGrams,
              lastConsumedGrams: isConsumption ? amount : item.lastConsumedGrams,
              lastConsumedAt: isConsumption ? DateTime.now().millisecondsSinceEpoch : item.lastConsumedAt,
            );
          }
          return item;
        }).toList();
        _inventory = AsyncData(updatedList);
      }

      if (reading.type == 'consumption' || reading.type == 'refill') {
        final action = reading.type == 'consumption' ? 'Used' : 'Refilled';
        final material = reading.material ?? 'Unknown Material';
        final amount = reading.amount?.toInt() ?? 0;
        
        final title = '$action $material';
        final body = '$amount grams ${reading.type == 'consumption' ? 'consumed' : 'added'}';
        
        // Add to internal notifications feed and show system push
        _notify(body, 'info', title: title);
        
        // Mutate activity locally
        if (_activity case AsyncData(value: final list)) {
          final newEvent = KEvent(
            type: reading.type!,
            material: reading.material ?? 'Unknown',
            amountGrams: reading.amount ?? 0,
            happenedAt: DateTime.now(),
            title: title,
            detail: body,
          );
          _activity = AsyncData([newEvent, ...list]);
        }
      }
      // Ensure UI updates with the newly mutated inventory and activity
      notifyListeners();
    });

    // Listen to Auth state changes natively
    auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (auth.isSignedIn && _activeDeviceId == null && _devices is AsyncIdle) {
      final info = auth.userInfo();
      _userName  = info['name']  ?? '';
      _userEmail = info['email'] ?? '';
      _loadDevices();
    }
  }

  // ── Boot sequence ─────────────────────────────────────────────────────────
  Future<void> boot() async {
    final prefs = await SharedPreferences.getInstance();
    _darkMode = prefs.getBool('dark_mode') ?? true;

    await auth.restore();
    if (auth.isSignedIn) {
      final info = auth.userInfo();
      _userName  = info['name']  ?? '';
      _userEmail = info['email'] ?? '';
      await _loadDevices();
    }
    _bootDone = true;
    notifyListeners();

    // FCM push setup
    _setupFcm();
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    api.disconnectLive();
    _devices     = const AsyncIdle();
    _inventory   = const AsyncIdle();
    _activity    = const AsyncIdle();
    _consumption = const AsyncIdle();
    _predictions = const AsyncIdle();
    _shopping    = const AsyncIdle();
    _score       = const AsyncIdle();
    _liveReading = null;
    _activeDeviceId = null;
    notifyListeners();
    await auth.signOut();
  }

  // ── Theme ─────────────────────────────────────────────────────────────────
  Future<void> toggleTheme() async {
    _darkMode = !_darkMode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _darkMode);
  }

  // ── Device management ─────────────────────────────────────────────────────
  Future<void> _loadDevices() async {
    _devices = const AsyncLoading();
    notifyListeners();
    try {
      final list = await api.fetchDevices();
      _devices = AsyncData(list);
      if (list.isNotEmpty) {
        // restore last active device
        final prefs = await SharedPreferences.getInstance();
        final saved = prefs.getString('active_device');
        _activeDeviceId = (saved != null && list.any((d) => d.id == saved))
            ? saved
            : list.first.id;
        await _onDeviceSelected();
      }
    } catch (e) {
      _devices = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> refreshDevices() => _loadDevices();

  Future<void> switchDevice(String deviceId) async {
    if (deviceId == _activeDeviceId) return;
    api.disconnectLive();
    _activeDeviceId = deviceId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_device', deviceId);
    _clearDeviceData();
    notifyListeners();
    await _onDeviceSelected();
  }

  Future<void> _onDeviceSelected() async {
    final id = _activeDeviceId;
    if (id == null || id.isEmpty) return;
    api.connectLive(id);
    await Future.wait([
      _loadInventory(),
      _loadActivity(),
      _loadConsumption('day'),
      _loadConsumption('week'),
      _loadPredictions(),
      _loadShopping(),
      _loadScore(),
    ]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('active_device', id);
  }

  void _clearDeviceData() {
    _liveReading  = null;
    _inventory    = const AsyncLoading();
    _activity     = const AsyncLoading();
    _consumption  = const AsyncLoading();
    _predictions  = const AsyncLoading();
    _shopping     = const AsyncLoading();
    _score        = const AsyncLoading();
  }

  Future<void> pairDevice(String deviceId, int sensorCount) async {
    _notify('Pairing device…', 'info');
    try {
      final ok = await api.pairDevice(deviceId, sensorCount);
      if (ok) {
        _notify('Device paired! Configure sensors next.', 'success');
        await _loadDevices();
      } else {
        _notify('Pairing failed. Try again.', 'alert');
      }
    } catch (e) {
      _notify('Pairing error: $e', 'alert');
    }
  }

  Future<void> unpairDevice(String deviceId) async {
    try {
      await api.unpairDevice(deviceId);
      _notify('Device removed.', 'info');
      await _loadDevices();
    } catch (e) {
      _notify('Could not unpair: $e', 'alert');
    }
  }

  Future<bool> saveConfig(
      String deviceId, List<KSensorConfig> sensors, bool isUpdate) async {
    try {
      final ok = await api.saveDeviceConfig(deviceId, sensors, isUpdate);
      if (ok) {
        _notify('Configuration saved!', 'success');
        // Do NOT _loadDevices() here, because it instantly unmounts DeviceSetupScreen
        // before we can push TareSyncScreen. Let the UI handle reloading.
      }
      return ok;
    } catch (e) {
      _notify('Save failed: $e', 'alert');
      return false;
    }
  }

  Future<void> tareDevice() async {
    final id = _activeDeviceId;
    if (id == null) return;
    _notify('Taring scale...', 'info');
    try {
      final ok = await api.sendDeviceCommand(id, 'tare');
      if (ok) {
        _notify('Scale tared successfully', 'success');
      } else {
        _notify('Failed to tare scale', 'alert');
      }
    } catch (e) {
      _notify('Tare error: $e', 'alert');
    }
  }

  // ── Data loaders ──────────────────────────────────────────────────────────
  Future<void> _loadInventory() async {
    final id = _activeDeviceId;
    if (id == null) return;
    _inventory = const AsyncLoading();
    notifyListeners();
    try {
      final list = await api.fetchInventory(id);
      _inventory = AsyncData(list);
      // Check for low-stock alerts
      for (final m in list) {
        if (m.inventoryLevel == InventoryLevel.critical) {
          _notify('${m.name} is critically low — refill needed!', 'alert',
              title: '⚠ Low Stock');
        } else if (m.weeklyLimitBreached) {
          _notify('${m.name} weekly health limit exceeded!', 'warning',
              title: '🏥 Health Alert');
        }
      }
    } catch (e) {
      _inventory = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> _loadActivity({String range = 'week'}) async {
    final id = _activeDeviceId;
    if (id == null) return;
    try {
      final list = await api.fetchActivity(id, range: range);
      _activity = AsyncData(list);
    } catch (e) {
      _activity = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> loadActivity({String range = 'week', bool showLoading = true}) async {
    if (showLoading) {
      _activity = const AsyncLoading();
      notifyListeners();
    }
    await _loadActivity(range: range);
  }

  Future<void> _loadConsumption(String range, {String? date}) async {
    final id = _activeDeviceId;
    if (id == null) return;
    _consumption = const AsyncLoading();
    notifyListeners();
    try {
      final result =
          await api.fetchConsumption(id, range, date: date);
      _consumption = AsyncData(result.summaries);
      _consumptionHistory = result.history;
    } catch (e) {
      _consumption = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> loadConsumption(String range, {String? date}) =>
      _loadConsumption(range, date: date);

  Future<void> _loadPredictions() async {
    final id = _activeDeviceId;
    if (id == null) return;
    try {
      final list = await api.fetchPredictions(id);
      _predictions = AsyncData(list);
    } catch (e) {
      _predictions = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> _loadShopping() async {
    final id = _activeDeviceId;
    if (id == null) return;
    try {
      final list = await api.fetchShoppingList(id);
      _shopping = AsyncData(list);
    } catch (e) {
      _shopping = AsyncError(e.toString());
    }
    notifyListeners();
  }

  Future<void> _loadScore() async {
    final id = _activeDeviceId;
    if (id == null) return;
    try {
      final s = await api.fetchKitchenScore(id);
      _score = s != null ? AsyncData(s) : const AsyncError('No data');
    } catch (e) {
      _score = AsyncError(e.toString());
    }
    notifyListeners();
  }

  /// Full refresh (call on pull-to-refresh)
  Future<void> refreshAll() async {
    final id = _activeDeviceId;
    if (id == null) {
      await _loadDevices();
      return;
    }
    await Future.wait([
      _loadInventory(),
      _loadActivity(),
      _loadConsumption('day'),
      _loadConsumption('week'),
      _loadPredictions(),
      _loadShopping(),
      _loadScore(),
    ]);
  }

  // ── Notifications ─────────────────────────────────────────────────────────
  void _notify(String body, String type, {String title = '', bool showPush = true}) {
    final notif = KNotification.simple(body, type, title: title);
    _notifications.insert(0, notif);
    if (_notifications.length > 50) _notifications.removeLast();
    notifyListeners();
    
    if (showPush) {
      _localNotificationsPlugin.show(
        notif.id.hashCode,
        notif.title.isEmpty ? 'Kitchen Alert' : notif.title,
        notif.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'kitchen_alerts_channel',
            'Kitchen Alerts',
            channelDescription: 'Alerts from Smart Kitchen devices',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@drawable/ic_notification',
            color: Color(0xFF7C3AED),
          ),
        ),
      );
    }
  }

  void pushNotification(String body, String type, {String title = ''}) =>
      _notify(body, type, title: title);

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  // ── FCM push ──────────────────────────────────────────────────────────────
  StreamSubscription<RemoteMessage>? _fcmSub;
  final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> _setupFcm() async {
    try {
      await FirebaseMessaging.instance.requestPermission();
      
      // Initialize local notifications
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@drawable/ic_notification');
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);
      await _localNotificationsPlugin.initialize(initializationSettings);

      _fcmSub ??= FirebaseMessaging.onMessage.listen((msg) {
        if (msg.notification != null) {
          final t = msg.notification!.title ?? '';
          final b = msg.notification!.body ?? 'New alert';
          final type = t.toLowerCase().contains('alert') ? 'alert' : 'info';
          _notify(b, type, title: t);
        }
      });
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await api.registerFcmToken(token);
      }
    } catch (e) {
      debugPrint('[FCM] setup error: $e');
    }
  }

  @override
  void dispose() {
    _liveReadingSub?.cancel();
    _fcmSub?.cancel();
    api.dispose();
    super.dispose();
  }
}
