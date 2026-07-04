import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:retry/retry.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/kitchen_models.dart';
import 'auth_service.dart';

/// KitchenOS API client
/// REST → AWS API Gateway HTTP
/// WebSocket → real-time sensor push
class KApiClient {
  String get _httpBase => dotenv.env['API_BASE_URL'] ?? 'https://0n9lx0dos1.execute-api.ap-south-1.amazonaws.com/Prod/';
  String get _wsUrl => dotenv.env['WEBSOCKET_URL'] ?? 'wss://aogj67w0wc.execute-api.ap-south-1.amazonaws.com/production';

  final KAuthService _auth;
  final _http = http.Client();

  // ── WebSocket state ───────────────────────────────────────────────────────
  WebSocketChannel?       _ws;
  StreamSubscription?     _wsSub;
  Timer?                  _wsRetry;
  String?                 _wsDeviceId;
  bool                    _wsStopRequested = false;

  final _readingStream =
      StreamController<KLiveReading>.broadcast();
  Stream<KLiveReading> get liveReadings => _readingStream.stream;

  KApiClient(this._auth);

  // ── Auth headers ──────────────────────────────────────────────────────────
  Future<Map<String, String>> _headers({String? deviceId}) async {
    final token = await _auth.freshToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      if (deviceId != null) 'x-device-id': deviceId,
    };
  }

  // ── Generic HTTP wrappers ─────────────────────────────────────────────────
  Future<http.Response> _get(String path, {String? deviceId}) {
    final uri = _buildUri(path, deviceId: deviceId);
    return _withRetry(() async {
      final h = await _headers(deviceId: deviceId);
      return _http.get(uri, headers: h).timeout(const Duration(seconds: 15));
    });
  }

  Future<http.Response> _post(String path, Map<String, dynamic> body,
      {String? deviceId}) {
    return _withRetry(() async {
      final h = await _headers(deviceId: deviceId);
      return _http
          .post(Uri.parse('$_httpBase$path'),
              headers: h, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
    });
  }

  Future<http.Response> _put(String path, Map<String, dynamic> body,
      {String? deviceId}) {
    return _withRetry(() async {
      final h = await _headers(deviceId: deviceId);
      return _http
          .put(Uri.parse('$_httpBase$path'),
              headers: h, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
    });
  }

  Future<http.Response> _delete(String path, Map<String, dynamic> body,
      {String? deviceId}) {
    return _withRetry(() async {
      final h = await _headers(deviceId: deviceId);
      return _http
          .delete(Uri.parse('$_httpBase$path'),
              headers: h, body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
    });
  }

  Future<T> _withRetry<T>(Future<T> Function() fn) => retry(
        fn,
        retryIf: (e) => e is SocketException || e is TimeoutException,
        maxAttempts: 2,
      );

  Uri _buildUri(String path, {String? deviceId}) {
    final base = '$_httpBase$path';
    if (deviceId == null) return Uri.parse(base);
    final sep = base.contains('?') ? '&' : '?';
    return Uri.parse('$base${sep}deviceId=$deviceId');
  }

  void _guard(http.Response r, String op) {
    if (r.statusCode == 401) {
      _auth.signOut();
      throw Exception('Session expired');
    }
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('$op → HTTP ${r.statusCode}');
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DEVICE ENDPOINTS (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KDevice>> fetchDevices() async {
    const doc = '''query {
      getDevices {
        id
        name
        isConfigured
        sensors {
          index
          materialName
          containerCapacity
          weeklyHealthLimit
        }
      }
    }''';

    try {
      final res = await Amplify.API.query(request: GraphQLRequest<String>(document: doc)).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getDevices'] as List?;
      if (data == null) return [];
      return data.map((e) => KDevice.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchDevices error: $e');
      return [];
    }
  }

  Future<bool> pairDevice(String deviceId, int sensorCount) async {
    const doc = '''mutation PairDevice(\$deviceId: ID!, \$dataCount: Int) {
      pairDevice(deviceId: \$deviceId, dataCount: \$dataCount)
    }''';

    try {
      final res = await Amplify.API.mutate(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId, 'dataCount': sensorCount},
        )
      ).response;
      if (res.errors.isNotEmpty) {
        throw Exception(res.errors.first.message);
      }
      return res.data != null;
    } catch (e) {
      debugPrint('pairDevice error: $e');
      rethrow;
    }
  }

  Future<bool> unpairDevice(String deviceId) async {
    // Unpair wasn't in GraphQL schema, fallback to REST if still needed or just return true for now
    final r = await _post('kitchenos/v1/devices/unpair', {'deviceId': deviceId});
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  Future<bool> saveDeviceConfig(String deviceId, List<KSensorConfig> sensors, bool isUpdate) async {
    const doc = '''mutation SaveDeviceConfig(\$deviceId: ID!, \$labels: [LabelInput]) {
      saveDeviceConfig(deviceId: \$deviceId, labels: \$labels)
    }''';

    try {
      final res = await Amplify.API.mutate(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {
            'deviceId': deviceId,
            'labels': sensors.map((s) => s.toJson()).toList(),
          },
        )
      ).response;
      if (res.errors.isNotEmpty) {
        throw Exception(res.errors.first.message);
      }
      return res.data != null;
    } catch (e) {
      debugPrint('saveDeviceConfig error: $e');
      rethrow;
    }
  }

  Future<bool> sendDeviceCommand(String deviceId, String action) async {
    const doc = '''mutation TriggerDeviceCommand(\$deviceId: ID!, \$action: String!) {
      triggerDeviceCommand(deviceId: \$deviceId, action: \$action)
    }''';

    try {
      final res = await Amplify.API.mutate(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId, 'action': action},
        )
      ).response;
      return res.data != null;
    } catch (e) {
      debugPrint('sendDeviceCommand error: $e');
      return false;
    }
  }


  // ══════════════════════════════════════════════════════════════════════════
  // LIVE DATA
  // ══════════════════════════════════════════════════════════════════════════

  Future<KLiveReading?> fetchLatestReading(String deviceId) async {
    final r = await _get('temperature', deviceId: deviceId);
    if (r.statusCode == 404) return null;
    _guard(r, 'fetchLatestReading');
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return KLiveReading.fromJson({...j, 'deviceId': deviceId});
  }

  // ══════════════════════════════════════════════════════════════════════════
  // INVENTORY / MATERIALS (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KMaterialStock>> fetchInventory(String deviceId) async {
    const doc = '''query GetInventoryStatus(\$deviceId: ID!) {
      getInventoryStatus(deviceId: \$deviceId) {
        name
        currentGrams
        capacityGrams
        usedTodayGrams
        usedYesterdayGrams
        usedThisWeekGrams
        healthLimitGrams
        weeklyLimitBreached
        lastConsumedGrams
        lastConsumedAt
        urgency
        material
        currentWeight
        capacity
        consumedToday
        consumedYesterday
        consumedThisWeek
        weeklyLimit
        weeklyLimitExceeded
        stockPercent
        weeklyPercent
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getInventoryStatus'] as List?;
      if (data == null) return [];
      return data.map((e) => KMaterialStock.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchInventory error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONSUMPTION ANALYTICS (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<({List<KConsumptionSummary> summaries, List<KTimePoint> history})>
      fetchConsumption(String deviceId, String range, {String? date}) async {
    const doc = '''query GetHealthMetrics(\$deviceId: ID!, \$range: String, \$dateStr: String) {
      getHealthMetrics(deviceId: \$deviceId, range: \$range, dateStr: \$dateStr) {
        aggregates {
          material
          consumedThisWeekGrams
          totalRefilledGrams
          weeklyLimitGrams
          isBreached
        }
        history {
          timestamp
          values
        }
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId, 'range': range, 'dateStr': date},
        )
      ).response;
      
      if (res.data == null) return (summaries: <KConsumptionSummary>[], history: <KTimePoint>[]);
      final data = jsonDecode(res.data!)['getHealthMetrics'];
      if (data == null) return (summaries: <KConsumptionSummary>[], history: <KTimePoint>[]);

      return (
        summaries: (data['aggregates'] as List? ?? [])
            .map((e) => KConsumptionSummary.fromJson(e))
            .toList(),
        history: (data['history'] as List? ?? [])
            .map((e) => KTimePoint.fromJson(e))
            .toList(),
      );
    } catch (e) {
      debugPrint('fetchConsumption error: $e');
      return (summaries: <KConsumptionSummary>[], history: <KTimePoint>[]);
    }
  }

  Future<List<KEvent>> fetchMaterialAnalytics(String material) async {
    const doc = '''query GetMaterialAnalytics(\$material: String!) {
      getMaterialAnalytics(material: \$material) {
        id
        happenedAt
        isConsumption
        isRefill
        amountGrams
        material
        title
        description
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'material': material},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getMaterialAnalytics'] as List?;
      if (data == null) return [];
      return data.map((e) => KEvent.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchMaterialAnalytics error: $e');
      return [];
    }
  }

  Future<List<KTimePoint>> fetchWeightHistory(String deviceId, String range) async {
    // Left as REST because getHealthMetrics returns history now, 
    // or fallback to REST if /history wasn't fully migrated
    final r = await _get('kitchenos/v1/health/history?range=$range', deviceId: deviceId);
    if (r.statusCode != 200) return [];
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (j['series'] as List? ?? [])
        .map((e) => KTimePoint.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PREDICTIONS (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KPrediction>> fetchPredictions(String deviceId) async {
    const doc = '''query GetPredictions(\$deviceId: ID!) {
      getPredictions(deviceId: \$deviceId) {
        material
        dailyAvgGrams
        daysRemaining
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getPredictions'] as List?;
      if (data == null) return [];
      return data.map((e) => KPrediction.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchPredictions error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHOPPING LIST (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KShoppingItem>> fetchShoppingList(String deviceId) async {
    const doc = '''query GetShoppingList(\$deviceId: ID!) {
      getShoppingList(deviceId: \$deviceId) {
        name
        currentGrams
        capacityGrams
        urgency
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getShoppingList'] as List?;
      if (data == null) return [];
      return data.map((e) => KShoppingItem.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchShoppingList error: $e');
      return [];
    }
  }

  Future<List<String>> fetchManualShoppingList(String deviceId) async {
    const doc = '''query GetManualShoppingList(\$deviceId: ID!) {
      getManualShoppingList(deviceId: \$deviceId) {
        itemName
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getManualShoppingList'] as List?;
      if (data == null) return [];
      return data.map((e) => e['itemName'] as String).toList();
    } catch (e) {
      debugPrint('fetchManualShoppingList error: $e');
      return [];
    }
  }

  Future<bool> addManualShoppingItem(String deviceId, String name) async {
    const doc = '''mutation AddManualShoppingItem(\$deviceId: ID!, \$name: String!) {
      addManualShoppingItem(deviceId: \$deviceId, name: \$name) {
        itemName
      }
    }''';

    try {
      final res = await Amplify.API.mutate(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId, 'name': name},
        )
      ).response;
      return res.data != null;
    } catch (e) {
      debugPrint('addManualShoppingItem error: $e');
      return false;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ACTIVITY FEED (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KEvent>> fetchActivity(String deviceId,
      {String range = 'week', String? date}) async {
    const doc = '''query GetActivityTimeline(\$deviceId: ID!) {
      getActivityTimeline(deviceId: \$deviceId) {
        id
        happenedAt
        isConsumption
        isRefill
        amountGrams
        material
        title
        description
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return [];
      final data = jsonDecode(res.data!)['getActivityTimeline'] as List?;
      if (data == null) return [];
      return data.map((e) => KEvent.fromJson(e)).toList();
    } catch (e) {
      debugPrint('fetchActivity error: $e');
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // INSIGHTS / KITCHEN SCORE (AppSync)
  // ══════════════════════════════════════════════════════════════════════════

  Future<KKitchenScore?> fetchKitchenScore(String deviceId) async {
    const doc = '''query GetInsights(\$deviceId: ID!) {
      getInsights(deviceId: \$deviceId) {
        score
        healthFraction
        wasteFraction
        freshnessFraction
      }
    }''';

    try {
      final res = await Amplify.API.query(
        request: GraphQLRequest<String>(
          document: doc,
          variables: {'deviceId': deviceId},
        )
      ).response;
      if (res.data == null) return null;
      final data = jsonDecode(res.data!)['getInsights'];
      if (data == null) return null;
      return KKitchenScore.fromJson(data);
    } catch (e) {
      debugPrint('fetchKitchenScore error: $e');
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FCM TOKEN
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> registerFcmToken(String token, {String? deviceId}) async {
    await _post('kitchenos/v1/fcm-token',
        {'token': token, if (deviceId != null) 'deviceId': deviceId});
  }

  Future<void> unregisterFcmToken(String token) async {
    await _delete('kitchenos/v1/fcm-token', {'token': token});
  }

  // ══════════════════════════════════════════════════════════════════════════
  // USER SETTINGS
  // ══════════════════════════════════════════════════════════════════════════

  Future<KUserSettings> fetchUserSettings() async {
    final r = await _get('kitchenos/v1/user/settings');
    if (r.statusCode == 404) return const KUserSettings();
    _guard(r, 'fetchUserSettings');
    return KUserSettings.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  Future<bool> saveUserSettings(KUserSettings settings) async {
    final r = await _put('kitchenos/v1/user/settings', settings.toJson());
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  Future<bool> testPushNotification() async {
    final r = await _post('kitchenos/v1/user/test-push', {});
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // APPSYNC SUBSCRIPTIONS
  // ══════════════════════════════════════════════════════════════════════════
  
  Stream<String>? subscribeToDeviceAlerts(String deviceId) {
    const doc = '''subscription OnDeviceAlert(\$deviceId: ID!) {
      onDeviceAlert(deviceId: \$deviceId) {
        message
      }
    }''';

    try {
      final req = GraphQLRequest<String>(
        document: doc,
        variables: {'deviceId': deviceId},
      );
      return Amplify.API.subscribe(req, onEstablished: () {}).map((event) {
        if (event.data == null) return '';
        final data = jsonDecode(event.data!)['onDeviceAlert'];
        return data?['message']?.toString() ?? '';
      });
    } catch (e) {
      debugPrint('subscribeToDeviceAlerts error: $e');
      return null;
    }
  }

  Stream<bool>? subscribeToShoppingListUpdates(String deviceId) {
    const doc = '''subscription OnShoppingListUpdated(\$deviceId: ID!) {
      onShoppingListUpdated(deviceId: \$deviceId) {
        updatedAt
      }
    }''';

    try {
      final req = GraphQLRequest<String>(
        document: doc,
        variables: {'deviceId': deviceId},
      );
      return Amplify.API.subscribe(req, onEstablished: () {}).map((event) => true);
    } catch (e) {
      debugPrint('subscribeToShoppingListUpdates error: $e');
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // WEBSOCKET – live weight push
  // ══════════════════════════════════════════════════════════════════════════

  void connectLive(String deviceId) {
    disconnectLive();
    _wsStopRequested = false;
    _wsDeviceId = deviceId;
    _openWs(deviceId);
  }

  void _openWs(String deviceId) {
    try {
      _ws = WebSocketChannel.connect(Uri.parse(_wsUrl));
      _wsSub = _ws!.stream.listen(
        (msg) {
          try {
            final data = jsonDecode(msg as String) as Map<String, dynamic>;
            if (data.containsKey('values') || data.containsKey('currentWeightGrams') || data.containsKey('m0')) {
              // Map the backend event payload to KLiveReading format
              List<double?> mappedWeights = [];
              if (data.containsKey('values')) {
                mappedWeights = (data['values'] as List?)?.map((e) => (e as num?)?.toDouble()).toList() ?? [];
              } else if (data.containsKey('m0')) {
                // Read sequentially m0, m1, m2...
                int i = 0;
                while (data.containsKey('m$i')) {
                  mappedWeights.add((data['m$i'] as num?)?.toDouble());
                  i++;
                }
              } else if (data.containsKey('currentWeightGrams')) {
                // If it's the Lambda broadcast format, we just put it at index 0 for now
                mappedWeights = [(data['currentWeightGrams'] as num).toDouble()];
              }
              
              _readingStream.add(KLiveReading(
                deviceId: deviceId,
                receivedAt: DateTime.now(),
                weights: mappedWeights,
                type: data['type']?.toString(),
                material: data['material']?.toString(),
                amount: (data['amountGrams'] as num?)?.toDouble() ?? (data['amount'] as num?)?.toDouble(),
              ));
              
              // If it's a consumption or refill, we can signal the store to refresh metrics
              if (data['type'] == 'consumption' || data['type'] == 'refill') {
                 // We need a way to notify the store. The easiest way is to add an event stream,
                 // or just pass a flag in KLiveReading!
              }
            }
          } catch (_) {}
        },
        onDone: _scheduleWsReconnect,
        onError: (_) => _scheduleWsReconnect(),
      );
      _ws!.sink.add(jsonEncode({'action': 'subscribe', 'deviceId': deviceId}));
    } catch (e) {
      debugPrint('[WS] connect failed: $e');
      _scheduleWsReconnect();
    }
  }

  void _scheduleWsReconnect() {
    if (_wsStopRequested || _wsDeviceId == null) return;
    if (_wsRetry?.isActive ?? false) return;
    _wsRetry = Timer(const Duration(seconds: 4), () {
      if (!_wsStopRequested && _wsDeviceId != null) {
        _openWs(_wsDeviceId!);
      }
    });
  }

  void disconnectLive() {
    _wsStopRequested = true;
    _wsDeviceId = null;
    _wsRetry?.cancel();
    _wsSub?.cancel();
    _ws?.sink.close();
    _ws = null;
  }

  void dispose() {
    disconnectLive();
    _readingStream.close();
    _http.close();
  }
}
