/// KitchenOS Data Models
/// Designed around the ESP32 MQTT events:
///   consumption → weight decreased
///   refill      → weight increased
library;

// ─────────────────────────────────────────────────────────────────────────────
// DEVICE
// ─────────────────────────────────────────────────────────────────────────────

/// One paired kitchen scale device
class KDevice {
  final String id;
  final String name;
  final bool isPaired;
  final bool isConfigured;
  final int sensorCount;
  final List<KSensorConfig> sensors;
  final bool isOnline;

  const KDevice({
    required this.id,
    this.name = 'My Scale',
    this.isPaired = false,
    this.isConfigured = false,
    this.sensorCount = 1,
    this.sensors = const [],
    this.isOnline = false,
  });

  bool get needsSetup => isPaired && !isConfigured;

  factory KDevice.fromJson(Map<String, dynamic> j) {
    final rawCount = j['scaleCount'] ?? j['dataCount'] ?? j['sensorCount'];
    final count = rawCount is num
        ? rawCount.toInt()
        : (rawCount is String ? int.tryParse(rawCount) : null) ?? 1;

    return KDevice(
      id: (j['deviceId'] ?? j['id']) as String? ?? '',
      name: j['name'] as String? ?? 'My Scale',
      isPaired: j.containsKey('isPaired')
          ? (((j['isPaired'] as num?)?.toInt() ?? 0) == 1)
          : true,
      isConfigured: (j['configured'] ?? j['isConfigured']) as bool? ?? false,
      isOnline: (j['isOnline'] as bool?) ?? false,
      sensorCount: count,
      sensors: ((j['labels'] ?? j['sensors']) as List?)
              ?.asMap()
              .entries
              .map((e) {
                final map = Map<String, dynamic>.from(e.value as Map);
                // Inject the array index as a fallback if 'index' is missing
                map['index'] = map['index'] ?? e.key;
                return KSensorConfig.fromJson(map);
              })
              .toList() ??
          [],
    );
  }

  KDevice copyWith({
    String? id,
    String? name,
    bool? isPaired,
    bool? isConfigured,
    int? sensorCount,
    List<KSensorConfig>? sensors,
    bool? isOnline,
  }) {
    return KDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      isPaired: isPaired ?? this.isPaired,
      isConfigured: isConfigured ?? this.isConfigured,
      sensorCount: sensorCount ?? this.sensorCount,
      sensors: sensors ?? this.sensors,
      isOnline: isOnline ?? this.isOnline,
    );
  }

  Map<String, dynamic> toJson() => {
        'deviceId': id,
        'name': name,
        'isPaired': isPaired ? 1 : 0,
        'configured': isConfigured,
        'dataCount': sensorCount,
        'labels': sensors.map((s) => s.toJson()).toList(),
      };
}

/// Per-sensor label + limits configuration
class KSensorConfig {
  final int index;
  final String materialName;
  final double containerCapacity; // grams
  final double weeklyHealthLimit; // grams/week (0 = no limit)

  const KSensorConfig({
    required this.index,
    required this.materialName,
    this.containerCapacity = 1000.0,
    this.weeklyHealthLimit = 0.0,
  });

  factory KSensorConfig.fromJson(Map<String, dynamic> j) => KSensorConfig(
        index: (j['index'] as num?)?.toInt() ?? 0,
        materialName: (j['name'] ?? j['materialName']) as String? ?? 'Material',
        containerCapacity:
            (j['capacity'] ?? j['containerCapacity'] as num?)?.toDouble() ??
                1000.0,
        weeklyHealthLimit:
            (j['weeklyLimit'] ?? j['weeklyHealthLimit'] as num?)?.toDouble() ??
                0.0,
      );

  Map<String, dynamic> toJson() => {
        'name': materialName,
        'capacity': containerCapacity,
        'weeklyLimit': weeklyHealthLimit,
      };

  KSensorConfig copyWith({
    String? materialName,
    double? containerCapacity,
    double? weeklyHealthLimit,
  }) =>
      KSensorConfig(
        index: index,
        materialName: materialName ?? this.materialName,
        containerCapacity: containerCapacity ?? this.containerCapacity,
        weeklyHealthLimit: weeklyHealthLimit ?? this.weeklyHealthLimit,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// LIVE READING (WebSocket push from ESP32 via Lambda)
// ─────────────────────────────────────────────────────────────────────────────

/// A single weight reading from all sensors
class KLiveReading {
  final String deviceId;
  final DateTime receivedAt;
  final List<double?> weights; // grams per sensor slot
  final String? type;
  final String? material;
  final double? amount;
  final double? currentWeightGrams;
  final String? status;
  final int? sensorIndex;
  final double? calibrationFactor;
  final bool? occupied;

  const KLiveReading({
    required this.deviceId,
    required this.receivedAt,
    required this.weights,
    this.type,
    this.material,
    this.amount,
    this.currentWeightGrams,
    this.status,
    this.sensorIndex,
    this.calibrationFactor,
    this.occupied,
  });

  bool get hasData => weights.any((w) => w != null && w >= 0);

  factory KLiveReading.fromJson(Map<String, dynamic> j) => KLiveReading(
        deviceId: j['deviceId']?.toString() ?? '',
        receivedAt: j['receivedAt'] != null
            ? DateTime.tryParse(j['receivedAt'].toString()) ?? DateTime.now()
            : DateTime.now(),
        weights: (j['weights'] as List?)
                ?.map((e) => (e as num?)?.toDouble())
                .toList() ??
            [],
        type: (j['event'] ?? j['type'])?.toString(),
        material: j['material']?.toString(),
        amount: (j['amountGrams'] ?? j['amount'] as num?)?.toDouble(),
        currentWeightGrams: (j['currentWeightGrams'] as num?)?.toDouble(),
        sensorIndex: (j['sensorIndex'] ??
                (j['channel'] != null ? (j['channel'] as num).toInt() - 1 : null))
            ?.toInt(),
        calibrationFactor: (j['factor'] as num?)?.toDouble(),
        occupied: j['occupied'] as bool?,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// INVENTORY (from backend kitchen/materials endpoint)
// ─────────────────────────────────────────────────────────────────────────────

/// Stock state for one material
class KMaterialStock {
  final String name;
  final double currentGrams;
  final double capacityGrams;
  final double usedTodayGrams;
  final double usedYesterdayGrams;
  final double usedThisWeekGrams;
  final double weeklyLimitGrams;
  final double stockPercent;
  final bool weeklyLimitBreached;
  final double weeklyUsedPercent;
  final String lastUpdated;
  final double? lastConsumedGrams;
  final int? lastConsumedAt;
  final double calories;
  final double sodiumMg;
  final double sugarGrams;
  final double fatGrams;

  const KMaterialStock({
    required this.name,
    this.currentGrams = 0,
    this.capacityGrams = 0,
    this.usedTodayGrams = 0,
    this.usedYesterdayGrams = 0,
    this.usedThisWeekGrams = 0,
    this.weeklyLimitGrams = 0,
    this.stockPercent = 0,
    this.weeklyLimitBreached = false,
    this.weeklyUsedPercent = 0,
    this.lastUpdated = '',
    this.lastConsumedGrams,
    this.lastConsumedAt,
    this.calories = 0,
    this.sodiumMg = 0,
    this.sugarGrams = 0,
    this.fatGrams = 0,
  });

  KMaterialStock copyWith({
    String? name,
    double? currentGrams,
    double? capacityGrams,
    double? usedTodayGrams,
    double? usedYesterdayGrams,
    double? usedThisWeekGrams,
    double? weeklyLimitGrams,
    double? stockPercent,
    bool? weeklyLimitBreached,
    double? weeklyUsedPercent,
    String? lastUpdated,
    double? lastConsumedGrams,
    int? lastConsumedAt,
    double? calories,
    double? sodiumMg,
    double? sugarGrams,
    double? fatGrams,
  }) {
    return KMaterialStock(
      name: name ?? this.name,
      currentGrams: currentGrams ?? this.currentGrams,
      capacityGrams: capacityGrams ?? this.capacityGrams,
      usedTodayGrams: usedTodayGrams ?? this.usedTodayGrams,
      usedYesterdayGrams: usedYesterdayGrams ?? this.usedYesterdayGrams,
      usedThisWeekGrams: usedThisWeekGrams ?? this.usedThisWeekGrams,
      weeklyLimitGrams: weeklyLimitGrams ?? this.weeklyLimitGrams,
      stockPercent: stockPercent ?? this.stockPercent,
      weeklyLimitBreached: weeklyLimitBreached ?? this.weeklyLimitBreached,
      weeklyUsedPercent: weeklyUsedPercent ?? this.weeklyUsedPercent,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      lastConsumedGrams: lastConsumedGrams ?? this.lastConsumedGrams,
      lastConsumedAt: lastConsumedAt ?? this.lastConsumedAt,
      calories: calories ?? this.calories,
      sodiumMg: sodiumMg ?? this.sodiumMg,
      sugarGrams: sugarGrams ?? this.sugarGrams,
      fatGrams: fatGrams ?? this.fatGrams,
    );
  }

  /// Inventory fill level 0–1
  double get fillFraction => stockPercent > 0
      ? (stockPercent / 100).clamp(0.0, 1.0)
      : (capacityGrams > 0
          ? (currentGrams / capacityGrams).clamp(0.0, 1.0)
          : 0.0);

  /// Health fraction 0–1 (weekly intake vs limit)
  double get healthFraction =>
      weeklyLimitGrams > 0 ? (weeklyUsedPercent / 100).clamp(0.0, 1.0) : 0.0;

  InventoryLevel get inventoryLevel {
    final f = fillFraction;
    if (f <= 0.1) return InventoryLevel.critical;
    if (f <= 0.25) return InventoryLevel.low;
    if (f <= 0.5) return InventoryLevel.medium;
    return InventoryLevel.full;
  }

  HealthLevel get healthLevel {
    if (weeklyLimitGrams <= 0) return HealthLevel.noLimit;
    if (weeklyLimitBreached || weeklyUsedPercent >= 100) {
      return HealthLevel.exceeded;
    }
    if (weeklyUsedPercent >= 80) return HealthLevel.warning;
    return HealthLevel.good;
  }

  factory KMaterialStock.fromJson(Map<String, dynamic> j) => KMaterialStock(
        name: (j['name'] ?? j['material']) as String? ?? '',
        currentGrams:
            (j['currentGrams'] ?? j['currentWeight'] as num?)?.toDouble() ?? 0,
        capacityGrams:
            (j['capacityGrams'] ?? j['capacity'] as num?)?.toDouble() ?? 0,
        usedTodayGrams:
            (j['usedTodayGrams'] ?? j['consumedToday'] as num?)?.toDouble() ??
                0,
        usedYesterdayGrams:
            (j['usedYesterdayGrams'] ?? j['consumedYesterday'] as num?)?.toDouble() ??
                0,
        usedThisWeekGrams:
            (j['usedThisWeekGrams'] ?? j['consumedThisWeek'] as num?)
                    ?.toDouble() ??
                0,
        weeklyLimitGrams:
            (j['healthLimitGrams'] ?? j['weeklyLimit'] as num?)?.toDouble() ??
                0,
        stockPercent: (j['stockPercent'] as num?)?.toDouble() ?? 0,
        weeklyLimitBreached:
            (j['weeklyLimitBreached'] ?? j['weeklyLimitExceeded']) as bool? ??
                false,
        weeklyUsedPercent: (j['weeklyPercent'] as num?)?.toDouble() ?? 0,
        lastUpdated: j['lastUpdated']?.toString() ?? '',
        lastConsumedGrams: (j['lastConsumedGrams'] as num?)?.toDouble(),
        lastConsumedAt: (j['lastConsumedAt'] as num?)?.toInt(),
        calories: (j['calories'] as num?)?.toDouble() ?? 0,
        sodiumMg: (j['sodiumMg'] as num?)?.toDouble() ?? 0,
        sugarGrams: (j['sugarGrams'] as num?)?.toDouble() ?? 0,
        fatGrams: (j['fatGrams'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'material': name,
        'currentWeight': currentGrams,
        'capacity': capacityGrams,
        'consumedToday': usedTodayGrams,
        'consumedYesterday': usedYesterdayGrams,
        'consumedThisWeek': usedThisWeekGrams,
        'weeklyLimit': weeklyLimitGrams,
        'stockPercent': stockPercent,
        'weeklyLimitExceeded': weeklyLimitBreached,
        'weeklyPercent': weeklyUsedPercent,
        'lastUpdated': lastUpdated,
      };
}

enum InventoryLevel { full, medium, low, critical }

enum HealthLevel { good, warning, exceeded, noLimit }

// ─────────────────────────────────────────────────────────────────────────────
// CONSUMPTION EVENT (from kitchen/activity endpoint)
// ─────────────────────────────────────────────────────────────────────────────

/// One event (consumption or refill) in the activity feed
class KEvent {
  final String type; // 'consumption' | 'refill' | 'alert' | 'presence'
  final String material;
  final double amountGrams;
  final DateTime happenedAt;
  final String title;
  final String detail;
  final bool occupied;
  final double calories;
  final double sodiumMg;
  final double sugarGrams;
  final double fatGrams;

  const KEvent({
    required this.type,
    required this.material,
    required this.amountGrams,
    required this.happenedAt,
    this.title = '',
    this.detail = '',
    this.occupied = false,
    this.calories = 0,
    this.sodiumMg = 0,
    this.sugarGrams = 0,
    this.fatGrams = 0,
  });

  bool get isConsumption => type == 'consumption';
  bool get isRefill => type == 'refill';
  bool get isAlert => type == 'alert';
  bool get isPresence => type == 'presence';
  bool get isTare => type == 'tare';
  bool get isOccupied => occupied || 
      title.contains('Occupied') || 
      title.contains('Entered') || 
      detail.toLowerCase().contains('entered') || 
      detail.toLowerCase().contains('occupied');

  factory KEvent.fromJson(Map<String, dynamic> j) {
    DateTime dt;
    final ts = j['happenedAt'] ?? j['timestamp'];
    try {
      if (ts is num) {
        final val = ts.toInt();
        dt = DateTime.fromMillisecondsSinceEpoch(val < 10000000000 ? val * 1000 : val).toLocal();
      } else if (ts is String) {
        final n = num.tryParse(ts);
        if (n != null) {
          final val = n.toInt();
          dt = DateTime.fromMillisecondsSinceEpoch(val < 10000000000 ? val * 1000 : val).toLocal();
        } else {
          dt = DateTime.parse(ts).toLocal();
        }
      } else {
        dt = DateTime.now();
      }
    } catch (_) {
      dt = DateTime.now();
    }

    final titleLower = (j['title']?.toString() ?? '').toLowerCase();
    final detailLower = (j['description']?.toString() ?? j['detail']?.toString() ?? '').toLowerCase();

    final isPresenceEvent = (j['type']?.toString() == 'presence') ||
        (j['type']?.toString() == 'presence_update') ||
        (j['isPresence'] == true) ||
        (j['material']?.toString() == 'System') ||
        titleLower.contains('occupied') ||
        titleLower.contains('entered') ||
        titleLower.contains('left');

    final isTareEvent = (j['type']?.toString() == 'tare') ||
        (j['isTare'] == true) ||
        titleLower.contains('zero') ||
        titleLower.contains('tare') ||
        detailLower.contains('zeroed') ||
        detailLower.contains('tared');

    String eventType;
    if (isTareEvent) {
      eventType = 'tare';
    } else if (isPresenceEvent) {
      eventType = 'presence';
    } else if (j['isRefill'] == true || j['type']?.toString() == 'refill') {
      eventType = 'refill';
    } else if (j['isConsumption'] == true || j['type']?.toString() == 'consumption') {
      eventType = 'consumption';
    } else {
      eventType = j['type']?.toString() ?? 'info';
    }

    final bool occupiedState = (j['occupied'] == true) ||
        (j['isOccupied'] == true) ||
        (j['title']?.toString().contains('Entered') ?? false) ||
        (j['title']?.toString().contains('Occupied') ?? false) ||
        (j['description']?.toString().toLowerCase().contains('entered') ?? false);

    return KEvent(
      type: eventType,
      material: j['material']?.toString() ?? (isPresenceEvent ? 'Kitchen Area' : ''),
      amountGrams: (j['amountGrams'] ?? j['amount'] as num?)?.toDouble() ?? 0,
      happenedAt: dt,
      title: j['title']?.toString() ?? '',
      detail: j['description']?.toString() ?? j['detail']?.toString() ?? '',
      occupied: occupiedState,
      calories: (j['calories'] as num?)?.toDouble() ?? 0,
      sodiumMg: (j['sodiumMg'] as num?)?.toDouble() ?? 0,
      sugarGrams: (j['sugarGrams'] as num?)?.toDouble() ?? 0,
      fatGrams: (j['fatGrams'] as num?)?.toDouble() ?? 0,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ANALYTICS
// ─────────────────────────────────────────────────────────────────────────────

/// Aggregated consumption for one material over a period
class KConsumptionSummary {
  final String material;
  final double totalConsumedGrams;
  final double totalRefilledGrams;
  final double currentGrams;
  final double capacityGrams;
  final double weeklyLimitGrams;
  final bool limitExceeded;
  final double calories;
  final double sodiumMg;
  final double sugarGrams;
  final double fatGrams;

  const KConsumptionSummary({
    required this.material,
    this.totalConsumedGrams = 0,
    this.totalRefilledGrams = 0,
    this.currentGrams = 0,
    this.capacityGrams = 0,
    this.weeklyLimitGrams = 0,
    this.limitExceeded = false,
    this.calories = 0,
    this.sodiumMg = 0,
    this.sugarGrams = 0,
    this.fatGrams = 0,
  });

  factory KConsumptionSummary.fromJson(Map<String, dynamic> j) =>
      KConsumptionSummary(
        material: j['material'] as String? ?? '',
        totalConsumedGrams:
            (j['consumedThisWeekGrams'] ?? j['consumed'] as num?)?.toDouble() ??
                0,
        totalRefilledGrams:
            (j['totalRefilledGrams'] ?? j['refilled'] as num?)?.toDouble() ?? 0,
        currentGrams:
            (j['currentGrams'] ?? j['currentWeight'] as num?)?.toDouble() ?? 0,
        capacityGrams:
            (j['capacityGrams'] ?? j['capacity'] as num?)?.toDouble() ?? 0,
        weeklyLimitGrams:
            (j['weeklyLimitGrams'] ?? j['weeklyLimit'] as num?)?.toDouble() ??
                0,
        limitExceeded:
            (j['isBreached'] ?? j['limitExceeded']) as bool? ?? false,
        calories: (j['calories'] as num?)?.toDouble() ?? 0,
        sodiumMg: (j['sodiumMg'] as num?)?.toDouble() ?? 0,
        sugarGrams: (j['sugarGrams'] as num?)?.toDouble() ?? 0,
        fatGrams: (j['fatGrams'] as num?)?.toDouble() ?? 0,
      );
}

/// History point for timeline charts
class KTimePoint {
  final DateTime time;
  final List<double?> values;

  const KTimePoint({required this.time, required this.values});

  factory KTimePoint.fromJson(Map<String, dynamic> j) {
    DateTime dt;
    final ts = j['timestamp'];
    try {
      final n = ts is num ? ts : num.tryParse(ts.toString()) ?? 0;
      dt = DateTime.fromMillisecondsSinceEpoch((n < 10000000000 ? n * 1000 : n).toInt()).toLocal();
    } catch (_) {
      dt = DateTime.now();
    }
    return KTimePoint(
      time: dt,
      values: (j['values'] as List?)
              ?.map((e) => (e as num?)?.toDouble())
              .toList() ??
          [],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PREDICTIONS
// ─────────────────────────────────────────────────────────────────────────────

class KPrediction {
  final String material;
  final int daysRemaining;
  final double dailyAvgGrams;
  final double currentGrams;
  final double stockPercent;
  final double trendPercent; // positive = increasing usage

  const KPrediction({
    required this.material,
    this.daysRemaining = 0,
    this.dailyAvgGrams = 0,
    this.currentGrams = 0,
    this.stockPercent = 0,
    this.trendPercent = 0,
  });

  factory KPrediction.fromJson(Map<String, dynamic> j) => KPrediction(
        material: j['material'] as String? ?? '',
        daysRemaining:
            (j['daysRemaining'] ?? j['remainingDays'] as num?)?.toInt() ?? 0,
        dailyAvgGrams:
            (j['dailyAvgGrams'] ?? j['dailyAverage'] as num?)?.toDouble() ?? 0,
        currentGrams:
            (j['currentGrams'] ?? j['currentWeight'] as num?)?.toDouble() ?? 0,
        stockPercent: (j['stockPercent'] as num?)?.toDouble() ?? 0,
        trendPercent: (j['trendPercent'] as num?)?.toDouble() ?? 0,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// SHOPPING LIST
// ─────────────────────────────────────────────────────────────────────────────

class KShoppingItem {
  final String material;
  final double currentGrams;
  final double targetGrams;
  final String urgency; // 'Critical' | 'Low' | 'OK'

  const KShoppingItem({
    required this.material,
    this.currentGrams = 0,
    this.targetGrams = 0,
    this.urgency = 'OK',
  });

  factory KShoppingItem.fromJson(Map<String, dynamic> j) => KShoppingItem(
        material: (j['name'] ?? j['material']) as String? ?? '',
        currentGrams:
            (j['currentGrams'] ?? j['currentWeight'] as num?)?.toDouble() ?? 0,
        targetGrams:
            (j['capacityGrams'] ?? j['target'] as num?)?.toDouble() ?? 0,
        urgency: (j['urgency'] ?? j['status']) as String? ?? 'OK',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// KITCHEN SCORE / INSIGHTS
// ─────────────────────────────────────────────────────────────────────────────

class KKitchenScore {
  final int score; // 0–100
  final List<String> aiObservations;
  final int lowStockCount;
  final int limitBreachCount;
  final double usedTodayGrams;
  final double usedWeekGrams;
  final double usedMonthGrams;
  final int refillsThisMonth;
  final int cookingSessionsThisMonth;
  final int? peakHour;
  final String? peakDayName;
  final String currentStatus;

  const KKitchenScore({
    this.score = 0,
    this.aiObservations = const [],
    this.lowStockCount = 0,
    this.limitBreachCount = 0,
    this.usedTodayGrams = 0,
    this.usedWeekGrams = 0,
    this.usedMonthGrams = 0,
    this.refillsThisMonth = 0,
    this.cookingSessionsThisMonth = 0,
    this.peakHour,
    this.peakDayName,
    this.currentStatus = "💤 Idle",
  });

  KKitchenScore copyWith({
    int? score,
    List<String>? aiObservations,
    int? lowStockCount,
    int? limitBreachCount,
    double? usedTodayGrams,
    double? usedWeekGrams,
    double? usedMonthGrams,
    int? refillsThisMonth,
    int? cookingSessionsThisMonth,
    int? peakHour,
    String? peakDayName,
    String? currentStatus,
  }) {
    return KKitchenScore(
      score: score ?? this.score,
      aiObservations: aiObservations ?? this.aiObservations,
      lowStockCount: lowStockCount ?? this.lowStockCount,
      limitBreachCount: limitBreachCount ?? this.limitBreachCount,
      usedTodayGrams: usedTodayGrams ?? this.usedTodayGrams,
      usedWeekGrams: usedWeekGrams ?? this.usedWeekGrams,
      usedMonthGrams: usedMonthGrams ?? this.usedMonthGrams,
      refillsThisMonth: refillsThisMonth ?? this.refillsThisMonth,
      cookingSessionsThisMonth: cookingSessionsThisMonth ?? this.cookingSessionsThisMonth,
      peakHour: peakHour ?? this.peakHour,
      peakDayName: peakDayName ?? this.peakDayName,
      currentStatus: currentStatus ?? this.currentStatus,
    );
  }

  factory KKitchenScore.fromJson(Map<String, dynamic> j) => KKitchenScore(
        score: (j['score'] as num?)?.toInt() ?? 0,
        aiObservations:
            (j['patterns'] as List?)?.map((e) => e.toString()).toList() ?? [],
        lowStockCount: (j['lowItemsCount'] as num?)?.toInt() ?? 0,
        limitBreachCount: (j['weeklyLimitsExceeded'] as num?)?.toInt() ?? 0,
        usedTodayGrams: (j['totalConsumedToday'] as num?)?.toDouble() ?? 0,
        usedWeekGrams: (j['totalConsumedWeek'] as num?)?.toDouble() ?? 0,
        usedMonthGrams: (j['totalConsumedMonth'] as num?)?.toDouble() ?? 0,
        refillsThisMonth: (j['refillCountMonth'] as num?)?.toInt() ?? 0,
        cookingSessionsThisMonth:
            (j['cookingSessionsMonth'] as num?)?.toInt() ?? 0,
        peakHour: (j['peakUsageHour'] as num?)?.toInt(),
        peakDayName: j['peakUsageDay'] as String?,
        currentStatus: j['currentStatus'] as String? ?? "💤 Idle",
      );

  Map<String, dynamic> toJson() => {
        'score': score,
        'patterns': aiObservations,
        'lowItemsCount': lowStockCount,
        'weeklyLimitsExceeded': limitBreachCount,
        'totalConsumedToday': usedTodayGrams,
        'totalConsumedWeek': usedWeekGrams,
        'totalConsumedMonth': usedMonthGrams,
        'refillCountMonth': refillsThisMonth,
        'cookingSessionsMonth': cookingSessionsThisMonth,
        'peakUsageHour': peakHour,
        'peakUsageDay': peakDayName,
        'currentStatus': currentStatus,
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// NOTIFICATION
// ─────────────────────────────────────────────────────────────────────────────

enum KNotifType { info, success, warning, alert }

class KNotification {
  final String id;
  final String title;
  final String body;
  final KNotifType type;
  final DateTime createdAt;

  KNotification({
    required this.id,
    required this.title,
    required this.body,
    this.type = KNotifType.info,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static KNotifType _typeFrom(String s) {
    switch (s.toLowerCase()) {
      case 'alert':
        return KNotifType.alert;
      case 'warning':
        return KNotifType.warning;
      case 'success':
        return KNotifType.success;
      default:
        return KNotifType.info;
    }
  }

  factory KNotification.simple(String body, String typeStr,
          {String title = ''}) =>
      KNotification(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.isEmpty ? _defaultTitle(_typeFrom(typeStr)) : title,
        body: body,
        type: _typeFrom(typeStr),
      );

  static String _defaultTitle(KNotifType t) {
    switch (t) {
      case KNotifType.alert:
        return 'Alert';
      case KNotifType.warning:
        return 'Warning';
      case KNotifType.success:
        return 'Success';
      default:
        return 'Info';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// USER SETTINGS
// ─────────────────────────────────────────────────────────────────────────────

class KUserSettings {
  final String themeMode;
  final bool pushEnabled;
  final int householdSize;
  final bool emailReportsEnabled;
  final String? emailReportRecipient;
  final Map<String, dynamic> notificationPreferences;

  const KUserSettings({
    this.themeMode = 'system',
    this.pushEnabled = true,
    this.householdSize = 1,
    this.emailReportsEnabled = true, // Default to ON as requested
    this.emailReportRecipient,
    this.notificationPreferences = const {
      'lowStock': true,
      'healthBreach': true,
      'freshness': true,
      'weeklyReport': true,
    },
  });

  factory KUserSettings.fromJson(Map<String, dynamic> j) {
    final dailyMap = j['dailyEmailReport'] as Map<String, dynamic>?;
    return KUserSettings(
      themeMode: j['themeMode'] as String? ?? 'system',
      pushEnabled: j['pushEnabled'] as bool? ?? true,
      householdSize: (j['householdSize'] as num?)?.toInt() ?? 1,
      emailReportsEnabled: j['emailReportsEnabled'] as bool? ?? (dailyMap?['enabled'] as bool?) ?? true,
      emailReportRecipient: j['emailReportRecipient'] as String? ?? (dailyMap?['recipientEmail'] as String?),
      notificationPreferences: j['notificationPreferences'] as Map<String, dynamic>? ?? {
        'lowStock': true,
        'healthBreach': true,
        'freshness': true,
        'weeklyReport': true,
      },
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode,
        'pushEnabled': pushEnabled,
        'householdSize': householdSize,
        'emailReportsEnabled': emailReportsEnabled,
        'emailReportRecipient': emailReportRecipient,
        'dailyEmailReport': {
          'enabled': emailReportsEnabled,
          if (emailReportRecipient != null) 'recipientEmail': emailReportRecipient,
        },
        'notificationPreferences': notificationPreferences,
      };

  KUserSettings copyWith({
    String? themeMode,
    bool? pushEnabled,
    int? householdSize,
    bool? emailReportsEnabled,
    String? emailReportRecipient,
    Map<String, dynamic>? notificationPreferences,
  }) {
    return KUserSettings(
      themeMode: themeMode ?? this.themeMode,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      householdSize: householdSize ?? this.householdSize,
      emailReportsEnabled: emailReportsEnabled ?? this.emailReportsEnabled,
      emailReportRecipient: emailReportRecipient ?? this.emailReportRecipient,
      notificationPreferences: notificationPreferences ?? this.notificationPreferences,
    );
  }
}
