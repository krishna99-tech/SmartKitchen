export interface DeviceScaleLabel {
  name: string;
  capacity?: number;
  weeklyLimit?: number;
}

export interface DeviceItem {
  deviceId: string;
  userId?: string | null;
  deviceName?: string;
  isPaired: boolean;
  isOnline: boolean;
  firmwareVersion?: string;
  scaleCount: number;
  labels: DeviceScaleLabel[];
  lastSeen?: string;
  wifiSsid?: string;
  ipAddress?: string;
  calibrationFactors?: number[];
  batteryPercent?: number;
  status: "ONLINE" | "OFFLINE" | "PROVISIONING";
  reportEmail?: string;
  dailyReportEnabled?: boolean;
}

export interface InventoryItem {
  deviceId: string;
  sensorIndex: number;
  materialName: string;
  currentWeight: number; // in grams
  targetWeight?: number;
  minThreshold: number;
  unit: "g" | "kg" | "oz" | "ml";
  isTared: boolean;
  lastUpdated: string;
  status: "NORMAL" | "LOW_STOCK" | "EMPTY" | "OVERLOAD";
  category?: string;
  consumedToday?: number;
  consumedYesterday?: number;
  consumedThisWeek?: number;
  weeklyLimit?: number;
  weeklyPercent?: number;
  dailyHistory?: Record<string, number>;
  lastConsumedAmount?: number;
  lastConsumedAt?: string | number;
}

export interface CognitoUserItem {
  username: string;
  name?: string;
  email?: string;
  sub: string;
  status: string;
  enabled: boolean;
  createdAt?: string;
  groups: string[];
  pairedDevicesCount: number;
}

export interface ActivityEventItem {
  id: string;
  deviceId: string;
  timestamp: string;
  rawTimestamp?: number;
  eventType: "presence" | "kitchen_entered" | "kitchen_vacated" | "weight_change" | "tare_event" | "alert" | string;
  sensorIndex?: number;
  materialName?: string;
  weightDelta?: number;
  currentWeight?: number;
  details?: string;
}

export interface UserSettingsItem {
  userId: string;
  units: "metric" | "imperial";
  lowStockAlerts: boolean;
  presenceAlerts: boolean;
  dailySummaryTime?: string;
  fcmTokenCount?: number;
}

export interface ReportScheduleItem {
  scheduleId: string;
  name?: string;
  deviceId: string;
  deviceName?: string;
  frequency: "daily" | "weekly";
  recipients: string[];
  dateRangeType: "today" | "yesterday" | "last_7_days" | "custom";
  startDate?: string | null;
  endDate?: string | null;
  enabled: boolean;
  createdAt: string;
  updatedAt?: string;
  lastRunAt?: string | null;
  lastStatus?: "SUCCESS" | "FAILED" | null;
  lastFileName?: string;
  lastError?: string;
}

export interface DynamoScanResult {
  items: Record<string, any>[];
  count: number;
  scannedCount: number;
  lastEvaluatedKey?: Record<string, any>;
  isMockData: boolean;
}

export interface ConsoleLogItem {
  id: string;
  deviceId: string;
  timestamp: string;
  rawTimestamp: number;
  level: "INFO" | "WARN" | "ERROR" | "DEBUG";
  source?: string;
  message: string;
  details?: Record<string, any>;
  ttl?: number;
}
