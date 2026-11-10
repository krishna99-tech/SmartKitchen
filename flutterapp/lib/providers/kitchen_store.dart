import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/kitchen_models.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';
import '../services/notification_service.dart';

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
  ThemeMode _themeMode = ThemeMode.system;
  String _userName   = '';
  String _userEmail  = '';

  bool   get bootDone   => _bootDone;
  ThemeMode get themeMode => _themeMode;
  String get userName   => _userName;
  set userName(String value) {
    _userName = value;
    notifyListeners();
  }
  String get userEmail  => _userEmail;

  String get displayName {
    if (_userName.isNotEmpty) return _userName;
    final info = auth.userInfo();
    final n = info['name'];
    return (n != null && n.isNotEmpty) ? n : 'User';
  }

  String get displayEmail {
    if (_userEmail.isNotEmpty) return _userEmail;
    final info = auth.userInfo();
    return info['email'] ?? '';
  }

  String get userInitials {
    final email = displayEmail;
    final name = displayName;
    if (email.isNotEmpty) return email[0].toUpperCase();
    if (name.isNotEmpty && name != 'User') return name[0].toUpperCase();
    return 'K';
  }

  DateTime? _joinedDate;
  DateTime? get memberSinceDate => _joinedDate ?? auth.memberSinceDate;

  String get memberSinceFormatted {
    final date = memberSinceDate;
    if (date != null) {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return 'Joined ${months[date.month - 1]} ${date.year}';
    }
    return 'Joined 2024';
  }

  final _storage = const FlutterSecureStorage();

  // ── User Settings ──────────────────────────────────────────────────────────
  KUserSettings _userSettings = const KUserSettings();
  KUserSettings get userSettings => _userSettings;

  bool _onboardingBypassed = false;
  bool get onboardingBypassed => _onboardingBypassed;
  void bypassOnboarding() {
    _onboardingBypassed = true;
    notifyListeners();
  }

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
  
  bool _isHardwareOnline = false;
  bool get isHardwareOnline => _isHardwareOnline;

  bool _isKitchenOccupied = false;
  bool get isKitchenOccupied => _isKitchenOccupied;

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

  // ── Score ─────────────────────────────────────────────────────────────────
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
      
      if (reading.type == 'hardware_status' && reading.status != null) {
        _isHardwareOnline = reading.status == 'online';
        notifyListeners();
        return;
      }

      // Any live telemetry or data from this device confirms it is actively communicating and online!
      if (!_isHardwareOnline && reading.deviceId.isNotEmpty) {
        _isHardwareOnline = true;
      }
      if (reading.occupied != null) {
        _isKitchenOccupied = reading.occupied!;
      }
      notifyListeners();
      
      // Mutate inventory locally for all events (even small updates) to avoid polling
      if (_inventory case AsyncData(value: final list)) {
        final updatedList = list.map((item) {
          if (item.name == reading.material) {
            final currentWeight = reading.currentWeightGrams ?? (reading.weights.isNotEmpty ? reading.weights.first : item.currentGrams) ?? item.currentGrams;
            final amount = (reading.amount ?? 0).abs();
            final isConsumption = reading.type == 'consumption';
            final isUnattended = reading.occupied == false;
            
            // Only add to consumed metrics if not an unattended shift
            final usedToday = (isConsumption && !isUnattended) ? item.usedTodayGrams + amount : item.usedTodayGrams;
            final usedWeek = (isConsumption && !isUnattended) ? item.usedThisWeekGrams + amount : item.usedThisWeekGrams;
            
            final newlyBreached = item.weeklyLimitGrams > 0 && !item.weeklyLimitBreached && usedWeek > item.weeklyLimitGrams;
            if (newlyBreached && isConsumption && !isUnattended) {
              _notify('${item.name} weekly health limit exceeded!', 'warning', title: '⚠️ Health Alert', showPush: true);
            }
            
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

      // Mutate consumption summaries locally
      if (_consumption case AsyncData(value: final list)) {
        final amount = (reading.amount ?? 0).abs();
        final updatedList = list.map((c) {
          if (c.material == reading.material) {
            final isConsumption = reading.type == 'consumption';
            final isRefill = reading.type == 'refill';
            final newConsumed = isConsumption ? c.totalConsumedGrams + amount : c.totalConsumedGrams;
            return KConsumptionSummary(
              material: c.material,
              totalConsumedGrams: newConsumed,
              totalRefilledGrams: isRefill ? c.totalRefilledGrams + amount : c.totalRefilledGrams,
              currentGrams: reading.currentWeightGrams ?? (reading.weights.isNotEmpty ? reading.weights.first : c.currentGrams) ?? c.currentGrams,
              capacityGrams: c.capacityGrams,
              weeklyLimitGrams: c.weeklyLimitGrams,
              limitExceeded: c.weeklyLimitGrams > 0 && newConsumed > c.weeklyLimitGrams,
            );
          }
          return c;
        }).toList();
        _consumption = AsyncData(updatedList);
      }


      if (reading.type == 'consumption' || reading.type == 'refill' || reading.type == 'tare' || reading.type == 'presence' || reading.type == 'presence_update') {
        final action = reading.type == 'tare' ? 'Zeroed' : 
                       (reading.type == 'presence' || reading.type == 'presence_update' ? 'Motion Detected' : 
                       (reading.type == 'consumption' ? 'Used' : 'Refilled'));
        final material = reading.material ?? (reading.type == 'presence' || reading.type == 'presence_update' ? 'Kitchen Area' : 'Unknown Material');
        final amount = reading.amount?.toInt() ?? 0;
        
        final isOccupied = reading.occupied ?? true;
        final title = reading.type == 'tare' ? 'Device Zeroed' : 
                      (reading.type == 'presence' || reading.type == 'presence_update' ? (isOccupied ? 'User Entered' : 'User Left') : '$action $material');
        final body = reading.type == 'tare' ? 'The device was zeroed (Tared).' : 
                     (reading.type == 'presence' || reading.type == 'presence_update' ? (isOccupied ? 'Someone entered the kitchen.' : 'No motion detected.') : 
                     '$amount grams ${reading.type == 'consumption' ? 'consumed' : 'added'}');
        
        // Add to internal notifications feed but do NOT show system push (prevents double push with FCM)
        _notify(body, 'info', title: title, showPush: false);
        
        // Mutate activity locally
        if (_activity case AsyncData(value: final list)) {
          final newEvent = KEvent(
            type: (reading.type == 'presence_update') ? 'presence' : reading.type!,
            material: material,
            amountGrams: reading.amount ?? 0,
            happenedAt: DateTime.now(),
            title: title,
            detail: body,
            occupied: isOccupied,
          );
          _activity = AsyncData([newEvent, ...list]);
        }
        
        // The ML Model banner on the home tab depends on recent activity.
        // Update the prediction instantly without waiting for a cloud refresh.
        final mlStatus = _predictKitchenStatus();
        if (_score case AsyncData(value: final s)) {
          _score = AsyncData(s.copyWith(currentStatus: mlStatus));
        } else {
          _score = AsyncData(KKitchenScore(
            score: 80,
            currentStatus: mlStatus,
          ));
        }
      }
      // Ensure UI updates with the newly mutated inventory and activity
      notifyListeners();
    });

    // Listen to Auth state changes natively
    auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (auth.isSignedIn) {
      final info = auth.userInfo();
      _userName  = info['name']  ?? _userName;
      _userEmail = info['email'] ?? _userEmail;
      
      // Run async boot sequence to prevent race conditions with user settings
      Future(() async {
        if (_activeDeviceId == null && _devices is AsyncIdle) {
          await _loadUserSettings();
          _loadDevices();
        }
        if (_userSettings.pushEnabled) {
          _setupFcm();
        }
      });
    }
    notifyListeners();
  }

  Future<void> _loadUserSettings() async {
    try {
      final settings = await api.fetchUserSettings();
      _userSettings = settings;
      _themeMode = _parseThemeMode(settings.themeMode);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load user settings: $e');
    }
  }

  ThemeMode _parseThemeMode(String modeStr) {
    switch (modeStr) {
      case 'dark': return ThemeMode.dark;
      case 'light': return ThemeMode.light;
      default: return ThemeMode.system;
    }
  }



  // ── Boot sequence ─────────────────────────────────────────────────────────
  Future<void> boot() async {
    final tmStr = await _storage.read(key: 'theme_mode');
    if (tmStr != null) {
      _themeMode = ThemeMode.values.firstWhere((e) => e.toString() == tmStr, orElse: () => ThemeMode.system);
    } else {
      // Legacy fallback
      final dm = await _storage.read(key: 'dark_mode');
      if (dm != null) {
        _themeMode = dm == 'true' ? ThemeMode.dark : ThemeMode.light;
      }
    }

    await auth.restore();
    if (auth.isSignedIn) {
      final info = auth.userInfo();
      _userName  = info['name']  ?? '';
      _userEmail = info['email'] ?? '';
      
      // Ensure joined date is persisted across logins
      final savedJoined = await _storage.read(key: 'user_joined_date_${info['userId'] ?? 'default'}');
      if (savedJoined != null) {
        _joinedDate = DateTime.tryParse(savedJoined);
      } else {
        final initialDate = auth.memberSinceDate ?? DateTime.now();
        _joinedDate = initialDate;
        await _storage.write(
          key: 'user_joined_date_${info['userId'] ?? 'default'}',
          value: initialDate.toIso8601String(),
        );
      }

      await _loadUserSettings();
      await _loadDevices();
    }
    _bootDone = true;
    notifyListeners();

    // FCM push setup
    if (auth.isSignedIn && _userSettings.pushEnabled) {
      _setupFcm();
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    try {
      final token = await FirebaseMessaging.instance.getToken().timeout(const Duration(seconds: 2));
      if (token != null) {
        await api.unregisterFcmToken(token).timeout(const Duration(seconds: 2));
      }
      await FirebaseMessaging.instance.deleteToken().timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('[FCM] Error unregistering token on logout: $e');
    }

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
    await _storage.delete(key: 'active_device');
    await auth.signOut();
  }

  // ── Theme ─────────────────────────────────────────────────────────────────
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _storage.write(key: 'theme_mode', value: mode.toString());
    
    if (auth.isSignedIn) {
      final modeStr = mode == ThemeMode.dark ? 'dark' : (mode == ThemeMode.light ? 'light' : 'system');
      await updateSettings(themeMode: modeStr);
    }
  }

  Future<void> updateSettings({
    String? themeMode, 
    bool? pushEnabled, 
    int? householdSize,
    bool? emailReportsEnabled,
    String? emailReportRecipient,
    Map<String, dynamic>? notificationPreferences,
  }) async {
    final oldHouseholdSize = _userSettings.householdSize;
    final newSettings = _userSettings.copyWith(
      themeMode: themeMode,
      pushEnabled: pushEnabled,
      householdSize: householdSize,
      emailReportsEnabled: emailReportsEnabled,
      emailReportRecipient: emailReportRecipient,
      notificationPreferences: notificationPreferences,
    );
    _userSettings = newSettings;
    notifyListeners();
    
    if (themeMode != null) {
      _themeMode = _parseThemeMode(themeMode);
      await _storage.write(key: 'theme_mode', value: _themeMode.toString());
      notifyListeners();
    }
    
    if (householdSize != null && householdSize != oldHouseholdSize) {
      // Background refresh so UI summaries (daily intake) update to new household division
      _loadConsumption('week');
    }

    try {
      await api.saveUserSettings(newSettings);
      if (pushEnabled != null) {
        if (pushEnabled) {
          _setupFcm();
        } else {
          final token = await FirebaseMessaging.instance.getToken().timeout(const Duration(seconds: 2));
          if (token != null) {
            await api.unregisterFcmToken(token).timeout(const Duration(seconds: 2));
          }
          await FirebaseMessaging.instance.deleteToken().timeout(const Duration(seconds: 2));
        }
      }
    } catch (e) {
      debugPrint('Failed to save settings to cloud: $e');
    }
  }

  /// Dispatches an immediate CSV report email for the currently paired appliance via Amazon SES us-east-1
  Future<Map<String, dynamic>> sendDeviceReportNow({
    String? recipientEmail,
    String? startDate,
    String? endDate,
  }) async {
    final devId = activeDeviceId;
    if (devId == null || devId.isEmpty) {
      throw Exception('No active kitchen appliance paired.');
    }
    final email = (recipientEmail != null && recipientEmail.isNotEmpty)
        ? recipientEmail
        : (_userSettings.emailReportRecipient ?? auth.userInfo()['email']);
    return await api.sendEmailReport(
      deviceId: devId,
      recipientEmail: email,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Downloads CSV report content directly for the currently paired appliance
  Future<String> downloadReportCsv({
    String? startDate,
    String? endDate,
  }) async {
    final devId = activeDeviceId;
    if (devId == null || devId.isEmpty) {
      throw Exception('No active kitchen appliance paired.');
    }
    return await api.downloadReportCsv(
      deviceId: devId,
      startDate: startDate,
      endDate: endDate,
    );
  }

  Future<void> testPushNotification() async {
    try {
      await _setupFcm();
      final ok = await api.testPushNotification();
      if (!ok) {
        _notify('Failed to send test notification.', 'alert');
      }
    } catch (e) {
      _notify('Error sending test notification: $e', 'alert');
    }
  }

  Future<void> cycleTheme() async {
    switch (_themeMode) {
      case ThemeMode.system:
        await setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        await setThemeMode(ThemeMode.light);
        break;
      case ThemeMode.light:
        await setThemeMode(ThemeMode.system);
        break;
    }
  }

  // ── Device management ─────────────────────────────────────────────────────
  Future<void> _loadDevices() async {
    _devices = const AsyncLoading();
    notifyListeners();
    try {
      final list = await api.fetchDevices();
      final adjustedList = list.map((d) {
        int sc = d.sensorCount;
        if (_pairedSensorCounts.containsKey(d.id) && d.sensors.isEmpty) {
          sc = _pairedSensorCounts[d.id]!;
        } else if (d.sensors.isNotEmpty && sc < d.sensors.length) {
          sc = d.sensors.length;
        }
        return d.copyWith(sensorCount: sc);
      }).toList();
      _devices = AsyncData(adjustedList);
      if (adjustedList.isNotEmpty) {
        // restore last active device
        final saved = await _storage.read(key: 'active_device');
        _activeDeviceId = (saved != null && adjustedList.any((d) => d.id == saved))
            ? saved
            : adjustedList.first.id;
        final currentDev = adjustedList.firstWhere((d) => d.id == _activeDeviceId, orElse: () => adjustedList.first);
        if (currentDev.isOnline) {
          _isHardwareOnline = true;
        }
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
    await _storage.write(key: 'active_device', value: deviceId);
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
    await _storage.write(key: 'active_device', value: id);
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

  // Temporary cache for sensor counts of newly paired devices
  final Map<String, int> _pairedSensorCounts = {};

  Future<void> pairDevice(String deviceId, int sensorCount) async {
    // Prevent duplicate pairing if the device is already owned
    if (_devices case AsyncData(value: final list)) {
      if (list.any((d) => d.id == deviceId)) {
        _notify('Device is already paired! Switching to it.', 'info', showPush: true);
        await switchDevice(deviceId);
        return;
      }
    }

    _notify('Pairing device...', 'info', showPush: true);
    try {
      final ok = await api.pairDevice(deviceId, sensorCount);
      if (ok) {
        _pairedSensorCounts[deviceId] = sensorCount;
        _notify('Device paired! Configure sensors next.', 'success', showPush: true);
        await _loadDevices();
        await switchDevice(deviceId);
      } else {
        _notify('Pairing failed. Try again.', 'alert', showPush: true);
      }
    } catch (e) {
      String msg = e.toString();
      if (msg.startsWith('Exception: ')) {
        msg = msg.substring(11);
      }
      _notify(msg, 'alert', showPush: true);
      rethrow;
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

  Future<void> updateWeeklyLimit(String materialName, double newLimit) async {
    final device = activeDevice;
    if (device == null) throw Exception('No active device');

    // Trigger notification and optimistically update state immediately
    if (_inventory case AsyncData(value: final list)) {
      try {
        final stock = list.firstWhere((s) => s.name == materialName);
        final wasBreached = stock.weeklyLimitGrams > 0 && stock.usedThisWeekGrams > stock.weeklyLimitGrams;
        final isBreachedNow = newLimit > 0 && stock.usedThisWeekGrams > newLimit;
        
        if (!wasBreached && isBreachedNow) {
          _notify('$materialName weekly health limit exceeded!', 'warning', title: '⚠️ Health Alert', showPush: true);
        }

        // Optimistic UI update
        final updatedList = list.map((s) {
          if (s.name == materialName) {
            return s.copyWith(
              weeklyLimitGrams: newLimit,
              weeklyLimitBreached: isBreachedNow,
            );
          }
          return s;
        }).toList();
        _inventory = AsyncData(updatedList);
        notifyListeners();
      } catch (_) {
        // Stock not found, skip manual notification
      }
    }

    final updatedSensors = device.sensors.map((s) {
      if (s.materialName == materialName) {
        return s.copyWith(weeklyHealthLimit: newLimit);
      }
      return s;
    }).toList();

    final ok = await api.saveDeviceConfig(device.id, updatedSensors, true);
    if (!ok) throw Exception('Failed to update limit in backend');
    
    // Refresh local state to reflect the change
    await Future.wait([
      _loadDevices(),
      _loadInventory(),
      _loadConsumption('week'),
    ]);
  }

  Future<void> tareStartDevice([String? deviceId, dynamic sensorIndex = 0]) async {
    final id = deviceId ?? _activeDeviceId;
    if (id == null) return;
    int sIdx = 0;
    if (sensorIndex is int) {
      sIdx = sensorIndex;
    } else if (sensorIndex is String) {
      final clean = sensorIndex.replaceAll(RegExp(r'[^0-9]'), '');
      sIdx = int.tryParse(clean) ?? 0;
    }
    try {
      await api.sendDeviceCommand(id, 'tare_start_$sIdx');
    } catch (e) {
      debugPrint('Failed to send tare_start: $e');
    }
  }

  Future<void> tareCancelDevice([String? deviceId]) async {
    final id = deviceId ?? _activeDeviceId;
    if (id == null) return;
    try {
      await api.sendDeviceCommand(id, 'tare_cancel');
    } catch (e) {
      debugPrint('Failed to send tare_cancel: $e');
    }
  }

  Future<void> tareDevice([String? deviceId, dynamic sensorIndex = 0]) async {
    final id = deviceId ?? _activeDeviceId;
    if (id == null) return;
    int sIdx = 0;
    if (sensorIndex is int) {
      sIdx = sensorIndex;
    } else if (sensorIndex is String) {
      final clean = sensorIndex.replaceAll(RegExp(r'[^0-9]'), '');
      sIdx = int.tryParse(clean) ?? 0;
    }
    _notify('Taring scale...', 'info');
    try {
      final ok = await api.sendDeviceCommand(id, 'tare_$sIdx');
      if (ok) {
        _notify('Scale tared successfully', 'success');
      } else {
        _notify('Failed to tare scale', 'alert');
      }
    } catch (e) {
      _notify('Tare error: $e', 'alert');
    }
  }

  Future<bool> calibrateDevice({required String deviceId, required String action, required String expectedStatus, required int scaleIndex}) async {
    try {
      final result = Completer<bool>();
      late StreamSubscription<KLiveReading> sub;
      sub = api.liveReadings.listen((reading) {
        if (reading.deviceId == deviceId &&
            (reading.sensorIndex == scaleIndex || reading.sensorIndex == null) &&
            (reading.type == expectedStatus || reading.type == 'calibration_error')) {
          if (!result.isCompleted) result.complete(reading.type == expectedStatus);
          sub.cancel();
        }
      });
      final sent = await api.sendDeviceCommand(deviceId, action);
      if (!sent) {
        await sub.cancel();
        return false;
      }
      return await result.future.timeout(const Duration(seconds: 15), onTimeout: () {
        sub.cancel();
        return false;
      });
    } catch (e) {
      debugPrint('calibrateDevice error: $e');
      return false;
    }
  }

  Future<void> calibrateCancelDevice(String deviceId) async {
    try {
      await api.sendDeviceCommand(deviceId, 'calib_cancel');
    } catch (e) {
      debugPrint('Failed to send calib_cancel: $e');
    }
  }

  // ── Data loaders ──────────────────────────────────────────────────────────
  Future<void> _loadInventory() async {
    final id = _activeDeviceId;
    if (id == null) return;
    
    // Remember previous state to avoid spamming notifications
    Map<String, bool> prevBreaches = {};
    Map<String, bool> prevCritical = {};
    if (_inventory case AsyncData(value: final oldList)) {
      for (final m in oldList) {
        prevBreaches[m.name] = m.weeklyLimitBreached;
        prevCritical[m.name] = m.inventoryLevel == InventoryLevel.critical;
      }
    }
    
    _inventory = const AsyncLoading();
    notifyListeners();
    try {
      final list = await api.fetchInventory(id);
      _inventory = AsyncData(list);
      // Check for low-stock alerts
      for (final m in list) {
        final wasCritical = prevCritical[m.name] ?? false;
        final wasBreached = prevBreaches[m.name] ?? false;
        
        if (m.inventoryLevel == InventoryLevel.critical && !wasCritical) {
          _notify('${m.name} is critically low — refill needed!', 'alert',
              title: '🚨 Low Stock', showPush: false);
        } else if (m.weeklyLimitBreached && !wasBreached) {
          _notify('${m.name} weekly health limit exceeded!', 'warning',
              title: '⚠️ Health Alert', showPush: false);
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
      final latestPresence = list.where((e) => e.isPresence).firstOrNull;
      if (latestPresence != null) {
        _isKitchenOccupied = latestPresence.isOccupied;
      }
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
  void _notify(String body, String type, {String title = '', bool showPush = false}) {
    final notif = KNotification.simple(body, type, title: title);
    _notifications.insert(0, notif);
    if (_notifications.length > 50) _notifications.removeLast();
    notifyListeners();
    
    if (showPush && _userSettings.pushEnabled) {
      NotificationService().showNotification(
        id: notif.id.hashCode,
        title: notif.title.isEmpty ? 'Kitchen Alert' : notif.title,
        body: notif.body,
      );
    }
  }

  void pushNotification(String body, String type, {String title = ''}) =>
      _notify(body, type, title: title);

  void clearNotifications() {
    _notifications.clear();
    NotificationService().cancelAll();
    notifyListeners();
  }

  Future<void> _loadScore() async {
    final id = _activeDeviceId;
    if (id == null) return;
    try {
      var s = await api.fetchKitchenScore(id);
      if (s != null) {
        final mlStatus = _predictKitchenStatus();
        s = s.copyWith(currentStatus: mlStatus);
        _score = AsyncData(s);
      }
    } catch (e) {
      _score = AsyncError(e.toString());
    }
    notifyListeners();
  }
  
  String _predictKitchenStatus() {
    final acts = activityAsync is AsyncData<List<KEvent>> 
        ? (activityAsync as AsyncData<List<KEvent>>).value 
        : <KEvent>[];
        
    if (acts.isEmpty) return "💤 Idle";
    
    final sorted = List<KEvent>.from(acts)..sort((a, b) => b.happenedAt.compareTo(a.happenedAt));
    final newest = sorted.first;
    
    // If the most recent event is the user leaving, instantly revert to Idle
    if (newest.isPresence && (newest.title.contains('Left') || newest.title.contains('Empty'))) {
      return "💤 Idle";
    }
    
    final now = DateTime.now();
    final currentHour = now.hour;
    
    final hoursSinceLast = now.difference(newest.happenedAt).inMinutes / 60.0;
    final thirtyMinsAgo = now.subtract(const Duration(minutes: 30));
    final recent = sorted.where((a) => a.happenedAt.isAfter(thirtyMinsAgo)).toList();
    
    int pCount = 0;
    int cCount = 0;
    for (final e in recent) {
      if (e.isPresence) pCount++;
      if (e.isConsumption && !e.isTare) cCount++;
    }
    
    if (recent.isEmpty && hoursSinceLast < 4) return "💤 Idle";
    
    return _knnPredict(currentHour.toDouble(), pCount.toDouble(), cCount.toDouble(), hoursSinceLast);
  }
  
  String _knnPredict(double h, double p, double c, double idle) {
    const k = 3;
    final trainingData = [
      [ [12.0, 4.0, 3.0, 0.0], "🍳 Heavy Meal Prep"],
      [ [8.0,  3.0, 2.0, 8.0], "🌅 Making Breakfast"],
      [ [13.0, 3.0, 2.0, 4.0], "🥪 Making Lunch"],
      [ [19.0, 3.0, 2.0, 5.0], "🍝 Making Dinner"],
      [ [23.0, 1.0, 1.0, 2.0], "🍪 Late Night Snacking"],
      [ [2.0,  2.0, 1.0, 4.0], "🍪 Late Night Snacking"],
      [ [15.0, 1.0, 1.0, 2.0], "🍎 Grabbing a Snack"],
      [ [10.0, 1.0, 0.0, 1.0], "🧹 Just Passing By / Cleaning"],
      [ [14.0, 2.0, 0.0, 2.0], "🧹 Just Passing By / Cleaning"],
      [ [20.0, 5.0, 0.0, 6.0], "🍕 Eating Takeout / Delivery?"],
      [ [13.0, 4.0, 0.0, 4.0], "🥡 Eating Takeout for Lunch?"],
      [ [8.0,  2.0, 0.0, 8.0], "☕ Just Grabbing Coffee / Water"],
      [ [12.0, 0.0, 0.0, 25.0], "✈️ Away from Home / Vacation"],
      [ [19.0, 0.0, 0.0, 9.0], "🏢 Away at Work / Out for the day"],
      [ [12.0, 0.0, 0.0, 5.0], "⚠️ Skipped Breakfast (or sleeping in!)"]
    ];
    
    double dist(List<double> f1, List<double> f2) {
      double hDiff = (f1[0] - f2[0]).abs();
      if (hDiff > 12) hDiff = 24 - hDiff;
      hDiff = hDiff / 12.0;
      double pDiff = (f1[1] - f2[1]).abs() / 10.0;
      double cDiff = (f1[2] - f2[2]).abs() / 5.0;
      double iDiff = (f1[3] - f2[3]).abs() / 24.0;
      return math.sqrt(hDiff*hDiff + pDiff*pDiff + cDiff*cDiff + iDiff*iDiff);
    }
    
    final distances = trainingData.map((d) {
      return {'label': d[1], 'dist': dist([h, p, c, idle], d[0] as List<double>)};
    }).toList();
    
    distances.sort((a, b) => (a['dist'] as double).compareTo(b['dist'] as double));
    
    final votes = <String, int>{};
    for (int i = 0; i < k; i++) {
      final lbl = distances[i]['label'] as String;
      votes[lbl] = (votes[lbl] ?? 0) + 1;
    }
    
    return votes.keys.reduce((a, b) => votes[a]! > votes[b]! ? a : b);
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    NotificationService().cancel(id.hashCode);
    notifyListeners();
  }

  // ── FCM push ──────────────────────────────────────────────────────────────
  StreamSubscription<RemoteMessage>? _fcmSub;
  StreamSubscription<String>? _fcmTokenSub;
  

  Future<void> _setupFcm() async {
    if (!_userSettings.pushEnabled) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      
      _fcmSub ??= FirebaseMessaging.onMessage.listen((msg) {
        if (msg.notification != null) {
          final t = msg.notification!.title ?? '';
          final b = msg.notification!.body ?? 'New alert';
          final type = t.toLowerCase().contains('alert') ? 'alert' : 'info';
          _notify(b, type, title: t, showPush: true);
        }
      });

      _fcmTokenSub ??= FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        api.registerFcmToken(newToken);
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
    _fcmTokenSub?.cancel();
    api.dispose();
    super.dispose();
  }
}
