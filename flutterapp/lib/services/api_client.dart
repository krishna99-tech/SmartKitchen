import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:retry/retry.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/kitchen_models.dart';
import 'auth_service.dart';

/// KitchenOS API client
/// REST → AWS API Gateway HTTP
/// WebSocket → real-time sensor push
class KApiClient {
  static const _httpBase =
      'https://0n9lx0dos1.execute-api.ap-south-1.amazonaws.com/Prod/';
  static const _wsUrl =
      'wss://aogj67w0wc.execute-api.ap-south-1.amazonaws.com/production';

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
  // DEVICE ENDPOINTS
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KDevice>> fetchDevices() async {
    final r = await _get('kitchenos/v1/devices');
    if (r.statusCode == 404) return [];
    _guard(r, 'fetchDevices');
    return (jsonDecode(r.body) as List)
        .map((e) => KDevice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<bool> pairDevice(String deviceId, int sensorCount) async {
    final r = await _post(
        'kitchenos/v1/devices/pair', {'deviceId': deviceId, 'dataCount': sensorCount});
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  Future<bool> unpairDevice(String deviceId) async {
    final r = await _post('kitchenos/v1/devices/unpair', {'deviceId': deviceId});
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  Future<bool> saveDeviceConfig(
      String deviceId, List<KSensorConfig> sensors, bool isUpdate) async {
    final body = {
      'deviceId': deviceId,
      'labels': sensors.map((s) => s.toJson()).toList(),
    };
    final r = await _put('kitchenos/v1/devices/config', body);
    return r.statusCode >= 200 && r.statusCode < 300;
  }

  Future<bool> sendDeviceCommand(String deviceId, String action) async {
    final body = {'deviceId': deviceId, 'action': action};
    final r = await _post('kitchenos/v1/devices/command', body);
    return r.statusCode >= 200 && r.statusCode < 300;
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
  // INVENTORY / MATERIALS
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KMaterialStock>> fetchInventory(String deviceId) async {
    final r = await _get('kitchenos/v1/inventory/status', deviceId: deviceId);
    if (r.statusCode == 404) return [];
    _guard(r, 'fetchInventory');
    return (jsonDecode(r.body) as List)
        .map((e) => KMaterialStock.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // CONSUMPTION ANALYTICS
  // ══════════════════════════════════════════════════════════════════════════

  Future<({List<KConsumptionSummary> summaries, List<KTimePoint> history})>
      fetchConsumption(String deviceId, String range, {String? date}) async {
    final q = date != null
        ? 'kitchenos/v1/health/metrics?range=$range&date=$date'
        : 'kitchenos/v1/health/metrics?range=$range';
    final r = await _get(q, deviceId: deviceId);
    if (r.statusCode != 200) {
      return (summaries: <KConsumptionSummary>[], history: <KTimePoint>[]);
    }
    final body = jsonDecode(r.body);
    if (body is List) {
      return (
        summaries: body
            .map((e) =>
                KConsumptionSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        history: <KTimePoint>[],
      );
    }
    final m = body as Map<String, dynamic>;
    return (
      summaries: (m['aggregates'] as List? ?? [])
          .map((e) => KConsumptionSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      history: (m['history'] as List? ?? [])
          .map((e) => KTimePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<List<KTimePoint>> fetchWeightHistory(
      String deviceId, String range) async {
    final r = await _get('kitchenos/v1/health/history?range=$range', deviceId: deviceId);
    if (r.statusCode != 200) return [];
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    return (j['series'] as List? ?? [])
        .map((e) => KTimePoint.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PREDICTIONS
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KPrediction>> fetchPredictions(String deviceId) async {
    final r = await _get('kitchenos/v1/predictions', deviceId: deviceId);
    if (r.statusCode == 404) return [];
    _guard(r, 'fetchPredictions');
    return (jsonDecode(r.body) as List)
        .map((e) => KPrediction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHOPPING LIST
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KShoppingItem>> fetchShoppingList(String deviceId) async {
    final r = await _get('kitchenos/v1/inventory/shopping-list', deviceId: deviceId);
    if (r.statusCode == 404) return [];
    _guard(r, 'fetchShoppingList');
    return (jsonDecode(r.body) as List)
        .map((e) => KShoppingItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ACTIVITY FEED
  // ══════════════════════════════════════════════════════════════════════════

  Future<List<KEvent>> fetchActivity(String deviceId,
      {String range = 'week', String? date}) async {
    final q = date != null
        ? 'kitchenos/v1/activity/timeline?range=$range&date=$date'
        : 'kitchenos/v1/activity/timeline?range=$range';
    final r = await _get(q, deviceId: deviceId);
    if (r.statusCode == 404) return [];
    _guard(r, 'fetchActivity');
    return (jsonDecode(r.body) as List)
        .map((e) => KEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // INSIGHTS / KITCHEN SCORE
  // ══════════════════════════════════════════════════════════════════════════

  Future<KKitchenScore?> fetchKitchenScore(String deviceId) async {
    final r = await _get('kitchenos/v1/insights', deviceId: deviceId);
    if (r.statusCode == 404) return null;
    _guard(r, 'fetchKitchenScore');
    return KKitchenScore.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FCM TOKEN
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> registerFcmToken(String token, {String? deviceId}) async {
    await _post('kitchenos/v1/fcm-token',
        {'token': token, if (deviceId != null) 'deviceId': deviceId});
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
            if (data.containsKey('values') || data.containsKey('currentWeightGrams')) {
              // Map the backend event payload to KLiveReading format
              List<double?> mappedWeights = [];
              if (data.containsKey('values')) {
                mappedWeights = (data['values'] as List?)?.map((e) => (e as num?)?.toDouble()).toList() ?? [];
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
