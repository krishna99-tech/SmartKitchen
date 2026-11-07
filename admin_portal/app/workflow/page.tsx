"use client";

import { useState, useCallback, useMemo } from "react";
import PageContainer from "@/components/PageContainer";
import { 
  ReactFlow, 
  Background, 
  Controls, 
  MiniMap, 
  Panel, 
  Handle, 
  Position, 
  NodeProps, 
  Edge, 
  Node,
  MarkerType,
  BackgroundVariant
} from "@xyflow/react";
import "@xyflow/react/dist/style.css";
import { 
  Cpu, 
  Wifi, 
  Cloud, 
  Database, 
  Smartphone, 
  Layers, 
  Radio, 
  Zap, 
  Send, 
  RotateCcw, 
  Volume2, 
  Bell, 
  CheckCircle2, 
  X, 
  ArrowRight, 
  ArrowLeft, 
  ArrowLeftRight,
  Filter,
  Code2,
  FileCode,
  Shield,
  Activity
} from "lucide-react";

// ─────────────────────────────────────────────────────────────────────────────
// Node Details Definition for Inspector Drawer
// ─────────────────────────────────────────────────────────────────────────────

interface ArchitectureNodeData extends Record<string, unknown> {
  id: string;
  title: string;
  subtitle: string;
  category: "hardware" | "cloud" | "database" | "client";
  layer: "@nodes" | "@aws" | "@flutterapp" | "@admin-portal";
  iconName: string;
  techStack: string[];
  description: string;
  files: string[];
  forwardRole: string;
  backwardRole: string;
  sampleForwardPayload?: string;
  sampleBackwardPayload?: string;
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom React Flow Node Component
// ─────────────────────────────────────────────────────────────────────────────

function ArchitectureNodeComponent({ data, selected }: NodeProps<Node<ArchitectureNodeData>>) {
  const nodeData = data as ArchitectureNodeData;
  const isHardware = nodeData.category === "hardware";
  const isCloud = nodeData.category === "cloud";
  const isDatabase = nodeData.category === "database";
  const isClient = nodeData.category === "client";

  const getBorderColor = () => {
    if (selected) return "ring-2 ring-emerald-500 border-emerald-500 shadow-lg shadow-emerald-500/20";
    if (isHardware) return "border-cyan-500/30 hover:border-cyan-500/60";
    if (isCloud) return "border-amber-500/30 hover:border-amber-500/60";
    if (isDatabase) return "border-blue-500/30 hover:border-blue-500/60";
    return "border-emerald-500/30 hover:border-emerald-500/60";
  };

  const getBadgeStyle = () => {
    if (isHardware) return "bg-cyan-500/10 text-cyan-400 border-cyan-500/20";
    if (isCloud) return "bg-amber-500/10 text-amber-400 border-amber-500/20";
    if (isDatabase) return "bg-blue-500/10 text-blue-400 border-blue-500/20";
    return "bg-emerald-500/10 text-emerald-400 border-emerald-500/20";
  };

  return (
    <div
      className={`w-72 p-4 rounded-2xl bg-zinc-950/95 border text-left transition-all duration-200 cursor-pointer shadow-xl ${getBorderColor()}`}
    >
      {/* React Flow Connection Handles */}
      <Handle
        type="target"
        position={Position.Left}
        className="w-2.5 h-2.5 !bg-zinc-400 border-2 !border-zinc-900 transition hover:!scale-125"
      />
      <Handle
        type="source"
        position={Position.Right}
        className="w-2.5 h-2.5 !bg-zinc-400 border-2 !border-zinc-900 transition hover:!scale-125"
      />

      {/* Header: Layer Badge & Icon */}
      <div className="flex items-center justify-between gap-2 mb-2.5">
        <span className={`text-[10px] font-mono font-bold uppercase tracking-wider px-2 py-0.5 rounded-full border ${getBadgeStyle()}`}>
          {nodeData.layer}
        </span>
        <span className="text-[10px] font-mono text-zinc-500 uppercase">
          {nodeData.category}
        </span>
      </div>

      {/* Title & Subtitle */}
      <div className="space-y-0.5 mb-3">
        <h4 className="text-sm font-bold text-white tracking-tight flex items-center gap-1.5">
          <span>{nodeData.title}</span>
        </h4>
        <p className="text-[11px] text-zinc-400 line-clamp-2 leading-relaxed">
          {nodeData.subtitle}
        </p>
      </div>

      {/* Tech Stack Pills */}
      <div className="flex flex-wrap gap-1 pt-2 border-t border-zinc-800/60">
        {nodeData.techStack.map((tech) => (
          <span
            key={tech}
            className="text-[9px] font-mono font-medium px-1.5 py-0.5 rounded bg-zinc-900 text-zinc-300 border border-zinc-800"
          >
            {tech}
          </span>
        ))}
      </div>
    </div>
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Initial Architecture Graph Definition
// ─────────────────────────────────────────────────────────────────────────────

const initialNodes: Node<ArchitectureNodeData>[] = [
  // ── Column 1: Hardware Layer (@nodes) ──
  {
    id: "nodeA",
    type: "architectureNode",
    position: { x: 50, y: 80 },
    data: {
      id: "nodeA",
      title: "Node A: Sensors & UI",
      subtitle: "6x HX711 Load Cell ADCs, PIR Motion Sensor, OLED / TFT Display & MLT-8530 PWM Buzzer",
      category: "hardware",
      layer: "@nodes",
      iconName: "Cpu",
      techStack: ["ESP32-WROOM", "HX711 24-bit", "PIR Motion", "FreeRTOS", "Adafruit GFX"],
      description: "Controls the physical scale measurement hardware. Continuously reads 24-bit raw counts from up to 6 load cells, applies EEPROM tare offsets & calibration factors, monitors PIR human motion, drives local display screens, and beeps buzzer alert tones.",
      files: [
        "firmware/main_ble/Nodes/KitchenOS_NodeA_UI/SensorManager.cpp",
        "firmware/main_ble/Nodes/KitchenOS_NodeA_UI/DisplayManager.cpp",
        "firmware/main_ble/Nodes/KitchenOS_NodeA_UI/BuzzerManager.cpp",
        "firmware/main_ble/Nodes/KitchenOS_NodeA_UI/State.cpp"
      ],
      forwardRole: "Packs stabilized weight changes, container tare events, and human presence triggers into JSON over high-speed UART.",
      backwardRole: "Executes tare zeroing, adjusts EEPROM calibration factors, tests buzzer patterns, and soft-reboots on command.",
      sampleForwardPayload: JSON.stringify({
        type: "sensor_update",
        sensorIndex: 1,
        name: "Olive Oil",
        weight: 342.5,
        isTare: false,
        timestamp: 1794084523
      }, null, 2),
      sampleBackwardPayload: JSON.stringify({
        cmd: "mqtt_action",
        action: "tare_d1",
        sensorIndex: 1
      }, null, 2),
    },
  },
  {
    id: "nodeB",
    type: "architectureNode",
    position: { x: 50, y: 380 },
    data: {
      id: "nodeB",
      title: "Node B: Network & Gateway",
      subtitle: "TLS 1.2 mTLS MQTT Client, FreeRTOS Event Queues, BLE Provisioning & Wi-Fi FSM",
      category: "hardware",
      layer: "@nodes",
      iconName: "Wifi",
      techStack: ["ESP32 Wi-Fi", "AWS IoT Device SDK", "mTLS X.509", "NimBLE GATT", "FreeRTOS"],
      description: "Dedicated networking co-processor. Manages BLE pairing with mobile app, connects to 2.4GHz Wi-Fi with exponential backoff, authenticates to AWS IoT Core via device X.509 certificate & private key, and bridges UART packets to/from MQTT topics.",
      files: [
        "firmware/main_ble/Nodes/KitchenOS_NodeB_Net/NetworkManager.cpp",
        "firmware/main_ble/Nodes/KitchenOS_NodeB_Net/CommsManager.cpp",
        "firmware/main_ble/Nodes/KitchenOS_NodeB_Net/StorageManager.cpp"
      ],
      forwardRole: "Drains eventQueue and publishes JSON payloads to MQTT topic kitchenos/{deviceId}/data with QoS 1.",
      backwardRole: "Subscribes to kitchen/{deviceId}/commands and kitchenos/{deviceId}/cmd, deserializes commands, and relays them to Node A via UART.",
      sampleForwardPayload: JSON.stringify({
        device: "KitchenOS-F07AB00B65F4",
        sensor: "d1",
        sensorIndex: 1,
        channel: 2,
        name: "Olive Oil",
        weight: 342.5,
        seq: 48,
        occupied: true,
        timestamp: 1794084523
      }, null, 2),
      sampleBackwardPayload: JSON.stringify({
        action: "tare_d1",
        timestamp: 1794084520
      }, null, 2),
    },
  },

  // ── Column 2: Ingestion & Rules (@aws) ──
  {
    id: "awsIotCore",
    type: "architectureNode",
    position: { x: 440, y: 80 },
    data: {
      id: "awsIotCore",
      title: "AWS IoT Core Broker",
      subtitle: "Device Gateway, Fleet Indexing, Connection Presence & Shadow Registry",
      category: "cloud",
      layer: "@aws",
      iconName: "Cloud",
      techStack: ["AWS IoT Core", "MQTT over TLS", "Fleet Indexing", "Device Shadows"],
      description: "Central IoT message broker. Authenticates devices using mutual TLS (port 8883), indexes device presence (online/offline heartbeats), and routes bi-directional payloads between physical hardware and cloud services.",
      files: [
        "aws/template.yaml (AWS::IoT::Thing, TopicRule)",
        "aws/lambdas/index.js (sendMqtt helper)"
      ],
      forwardRole: "Ingests telemetry stream on kitchenos/+/data and presence lifecycle events ($aws/events/presence/+).",
      backwardRole: "Publishes commands to kitchen/{deviceId}/commands when requested by mobile app or admin portal.",
      sampleForwardPayload: "Topic: kitchenos/KitchenOS-F07AB00B65F4/data\nQoS: 1",
      sampleBackwardPayload: "Topic: kitchen/KitchenOS-F07AB00B65F4/commands\nAction: tare_d1 | buzzer | reboot",
    },
  },
  {
    id: "iotRules",
    type: "architectureNode",
    position: { x: 440, y: 380 },
    data: {
      id: "iotRules",
      title: "IoT Core SQL Rules Engine",
      subtitle: "Filter rules routing incoming telemetry directly to serverless processing",
      category: "cloud",
      layer: "@aws",
      iconName: "Zap",
      techStack: ["AWS IoT SQL", "EventBridge", "IAM Roles"],
      description: "Evaluates SQL statement: SELECT * FROM 'kitchenos/+/data' and SELECT * FROM '$aws/events/presence/+' and immediately triggers the KitchenOSUnifiedFunction Lambda with zero idle compute cost.",
      files: [
        "aws/template.yaml (KitchenOSTopicRule)"
      ],
      forwardRole: "Extracts MQTT message payload and passes it as an invocation event to the Unified Lambda.",
      backwardRole: "Pass-through for command execution validation.",
    },
  },

  // ── Column 3: Compute & Database (@aws) ──
  {
    id: "awsLambda",
    type: "architectureNode",
    position: { x: 830, y: 60 },
    data: {
      id: "awsLambda",
      title: "Unified Lambda Engine",
      subtitle: "Concurrency-controlled delta calculation, ghost filters & K-NN status ML",
      category: "cloud",
      layer: "@aws",
      iconName: "Layers",
      techStack: ["Node.js 20", "AWS SDK v3", "Optimistic Locking", "K-NN ML", "Firebase Admin"],
      description: "Core business logic engine. Calculates weight deltas with optimistic version concurrency (ConditionalCheckFailedException handling), neutralizes ±61g transient ghost lift spikes, checks weekly health limits, runs K-NN kitchen meal prep prediction, and logs activity events.",
      files: [
        "aws/lambdas/index.js (handleIotEvent, triggerDeviceCommand)",
        "aws/lambdas/analytics.js (predictKitchenStatus, knnPredict)",
        "aws/lambdas/reminders.js (checkAndSendPushNotifications)"
      ],
      forwardRole: "Updates KitchenOS_Inventory, creates entries in KitchenOS_Activity, dispatches FCM pushes, and broadcasts to WebSockets.",
      backwardRole: "Validates incoming GraphQL mutations (triggerDeviceCommand) and publishes MQTT command to AWS IoT Core.",
      sampleForwardPayload: JSON.stringify({
        deviceId: "KitchenOS-F07AB00B65F4",
        material: "Olive Oil",
        currentWeight: 342.5,
        consumedToday: 18.0,
        consumedThisWeek: 42.0,
        type: "consumption",
        amount: 18.0
      }, null, 2),
      sampleBackwardPayload: JSON.stringify({
        action: "tare_d1",
        deviceId: "KitchenOS-F07AB00B65F4"
      }, null, 2),
    },
  },
  {
    id: "dynamoDb",
    type: "architectureNode",
    position: { x: 830, y: 380 },
    data: {
      id: "dynamoDb",
      title: "Amazon DynamoDB",
      subtitle: "Fleet, Inventory, Activity Timeline, User Preferences & Push Token Tables",
      category: "database",
      layer: "@aws",
      iconName: "Database",
      techStack: ["DynamoDB", "Single-Digit ms Latency", "Composite Keys", "Atomic Counters"],
      description: "Stores all system state across 5 core tables: KitchenOS_Devices (hardware fleet registry), KitchenOS_Inventory (6 load cell channels per device), KitchenOS_Activity (PIR presence & tare/refill events), KitchenOS_UserSettings, and KitchenOS_FcmTokens.",
      files: [
        "KitchenOS_Devices ({ deviceId })",
        "KitchenOS_Inventory ({ deviceId, material })",
        "KitchenOS_Activity ({ deviceId, timestamp })",
        "KitchenOS_UserSettings ({ userId })",
        "KitchenOS_FcmTokens ({ userId })"
      ],
      forwardRole: "Persists real-time weight changes, daily history maps, and timeline activity events.",
      backwardRole: "Provides device labels, calibration factors, and user ownership mappings for commands.",
    },
  },

  // ── Column 4: Client APIs & Push (@aws to Clients) ──
  {
    id: "appSync",
    type: "architectureNode",
    position: { x: 1220, y: 80 },
    data: {
      id: "appSync",
      title: "AWS AppSync & GraphQL",
      subtitle: "Managed GraphQL API with real-time WebSocket subscriptions & Cognito auth",
      category: "cloud",
      layer: "@aws",
      iconName: "Radio",
      techStack: ["GraphQL", "WebSockets", "Cognito User Pools", "AppSync Subscriptions"],
      description: "Provides unified API endpoint for the Flutter mobile application. Powers live query queries (getActivityTimeline, getInventoryStatus), mutations (triggerDeviceCommand, saveDeviceConfig), and pushes live weight events over persistent WebSocket connections.",
      files: [
        "aws/schema.graphql",
        "flutterapp/lib/services/api_client.dart",
        "flutterapp/lib/services/api_service.dart"
      ],
      forwardRole: "Pushes real-time inventory updates and activity events to subscribed Flutter mobile clients.",
      backwardRole: "Receives GraphQL mutations from mobile app (tare, buzzer, reboot) and delegates to Lambda.",
    },
  },
  {
    id: "fcm",
    type: "architectureNode",
    position: { x: 1220, y: 380 },
    data: {
      id: "fcm",
      title: "Firebase Cloud Messaging",
      subtitle: "Push notification gateway for background mobile alerts and restock reminders",
      category: "cloud",
      layer: "@aws",
      iconName: "Bell",
      techStack: ["FCM v1 HTTP API", "Firebase Admin SDK", "APNs / Android Notification Channels"],
      description: "Dispatches background alerts to user smartphones when container weights drop below critical threshold (<10%), when weekly sugar/sodium limits are breached, or when unattended kitchen movement is detected.",
      files: [
        "aws/lambdas/reminders.js",
        "flutterapp/lib/services/notification_service.dart"
      ],
      forwardRole: "Sends push notifications to registered FCM tokens stored in KitchenOS_FcmTokens table.",
      backwardRole: "N/A (Notification delivery only).",
    },
  },

  // ── Column 5: Presentation Layer (@flutterapp & @admin-portal) ──
  {
    id: "flutterApp",
    type: "architectureNode",
    position: { x: 1610, y: 80 },
    data: {
      id: "flutterApp",
      title: "KitchenOS Flutter App",
      subtitle: "Mobile client with K-NN meal status, BLE pairing, Tare wizard & health analytics",
      category: "client",
      layer: "@flutterapp",
      iconName: "Smartphone",
      techStack: ["Flutter 3.x", "Dart", "Amplify SDK", "Provider", "FlutterBluePlus"],
      description: "Primary consumer mobile experience. Features 240x240 QR pairing camera, BLE Wi-Fi provisioning, live inventory container cards, interactive Tare Sync screen, PIR motion presence radar cards, and K-NN smart meal prep suggestions.",
      files: [
        "flutterapp/lib/providers/kitchen_store.dart",
        "flutterapp/lib/screens/tare_sync_screen.dart",
        "flutterapp/lib/widgets/kitchen_widgets.dart",
        "flutterapp/lib/screens/tabs/home_tab.dart",
        "flutterapp/lib/screens/tabs/activity_tab.dart"
      ],
      forwardRole: "Displays live weights, updates inventory progress bars, and renders timeline activity feeds.",
      backwardRole: "Dispatches tare commands (tare_start, tare_d0...d5), buzzer test pulses, and load cell calibration commands.",
    },
  },
  {
    id: "adminPortal",
    type: "architectureNode",
    position: { x: 1610, y: 380 },
    data: {
      id: "adminPortal",
      title: "KitchenOS Admin Portal",
      subtitle: "Next.js 16 management console with direct DynamoDB CRUD & fleet diagnostics",
      category: "client",
      layer: "@admin-portal",
      iconName: "Activity",
      techStack: ["Next.js 16", "React 19", "Tailwind CSS v4", "Lucide", "Turnstile"],
      description: "Enterprise management dashboard. Provides direct DynamoDB item inspector with Card Layout toggle, 24H IST live clock, fleet remote hardware command console (buzzer/tare/reboot), Cognito user management, and QR provisioning badge generator.",
      files: [
        "admin_portal/app/devices/page.tsx",
        "admin_portal/app/explorer/page.tsx",
        "admin_portal/app/qr/page.tsx",
        "admin_portal/components/JsonModal.tsx"
      ],
      forwardRole: "Scans DynamoDB and queries IoT presence to monitor fleet health and activity in real time.",
      backwardRole: "Publishes direct MQTT commands via AWS IoT Data Plane to zero tare, test buzzer, soft reboot, or unpair nodes.",
    },
  },
];

// ─────────────────────────────────────────────────────────────────────────────
// Initial Bidirectional Edges Definition
// ─────────────────────────────────────────────────────────────────────────────

const initialEdges: Edge[] = [
  // ── FORWARD FLOW: Hardware Telemetry ➔ AWS ➔ Clients (Emerald Green) ──
  {
    id: "e-nodeA-nodeB",
    source: "nodeA",
    target: "nodeB",
    animated: true,
    label: "UART Serial2 (@115200)",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-nodeB-iotCore",
    source: "nodeB",
    target: "awsIotCore",
    animated: true,
    label: "MQTT: kitchenos/+/data",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-iotCore-rules",
    source: "awsIotCore",
    target: "iotRules",
    animated: true,
    label: "SQL Rule Trigger",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-rules-lambda",
    source: "iotRules",
    target: "awsLambda",
    animated: true,
    label: "Lambda Invocation",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-lambda-dynamo",
    source: "awsLambda",
    target: "dynamoDb",
    animated: true,
    label: "PutCommand / UpdateCommand",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-lambda-appSync",
    source: "awsLambda",
    target: "appSync",
    animated: true,
    label: "Live Broadcast",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-lambda-fcm",
    source: "awsLambda",
    target: "fcm",
    animated: true,
    label: "FCM Push Dispatch",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-appSync-flutter",
    source: "appSync",
    target: "flutterApp",
    animated: true,
    label: "GraphQL Subscription",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-fcm-flutter",
    source: "fcm",
    target: "flutterApp",
    animated: true,
    label: "Background Push Alerts",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },
  {
    id: "e-dynamo-admin",
    source: "dynamoDb",
    target: "adminPortal",
    animated: true,
    label: "Live DynamoDB Scan",
    style: { stroke: "#10B981", strokeWidth: 2 },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#10B981" },
    data: { flow: "forward" },
  },

  // ── BACKWARD FLOW: Mobile & Admin Commands ➔ AWS IoT ➔ Hardware (Coral / Amber) ──
  {
    id: "e-flutter-appSync-cmd",
    source: "flutterApp",
    target: "appSync",
    animated: true,
    label: "triggerDeviceCommand()",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
  {
    id: "e-appSync-lambda-cmd",
    source: "appSync",
    target: "awsLambda",
    animated: true,
    label: "Mutation Resolver",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
  {
    id: "e-admin-iotCore-cmd",
    source: "adminPortal",
    target: "awsIotCore",
    animated: true,
    label: "IoT Data Plane Publish",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
  {
    id: "e-lambda-iotCore-cmd",
    source: "awsLambda",
    target: "awsIotCore",
    animated: true,
    label: "MQTT: kitchen/+/commands",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
  {
    id: "e-iotCore-nodeB-cmd",
    source: "awsIotCore",
    target: "nodeB",
    animated: true,
    label: "MQTT Subscribed Packet",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
  {
    id: "e-nodeB-nodeA-cmd",
    source: "nodeB",
    target: "nodeA",
    animated: true,
    label: "UART: mqtt_action ('tare_d1')",
    style: { stroke: "#F59E0B", strokeWidth: 2, strokeDasharray: "5,5" },
    markerEnd: { type: MarkerType.ArrowClosed, color: "#F59E0B" },
    data: { flow: "backward" },
  },
];

// ─────────────────────────────────────────────────────────────────────────────
// Main Workflow Page Component
// ─────────────────────────────────────────────────────────────────────────────

export default function SystemWorkflowPage() {
  const [filterMode, setFilterMode] = useState<"all" | "forward" | "backward">("all");
  const [selectedNode, setSelectedNode] = useState<ArchitectureNodeData | null>(null);

  // Register custom node types
  const nodeTypes = useMemo(() => ({ architectureNode: ArchitectureNodeComponent }), []);

  // Filter edges based on user toggle
  const filteredEdges = useMemo(() => {
    if (filterMode === "all") return initialEdges;
    return initialEdges.filter((edge) => (edge.data as any)?.flow === filterMode);
  }, [filterMode]);

  // Handle node selection
  const onNodeClick = useCallback((_: any, node: Node) => {
    setSelectedNode(node.data as unknown as ArchitectureNodeData);
  }, []);

  return (
    <PageContainer
      title="End-to-End System Architecture Flow"
      subtitle="Interactive bidirectional pipeline map from ESP32 Dual-Nodes (@nodes) through AWS Cloud (@aws) to Flutter App (@flutterapp) and back"
    >
      <div className="relative w-full h-[calc(100vh-12rem)] min-h-[650px] rounded-2xl bg-zinc-950 border border-zinc-800 overflow-hidden shadow-2xl flex">
        {/* React Flow Canvas Container */}
        <div className="flex-1 h-full relative">
          <ReactFlow
            nodes={initialNodes}
            edges={filteredEdges}
            nodeTypes={nodeTypes}
            onNodeClick={onNodeClick}
            fitView
            minZoom={0.3}
            maxZoom={1.5}
            defaultViewport={{ x: 0, y: 0, zoom: 0.7 }}
          >
            <Background variant={BackgroundVariant.Dots} gap={20} size={1} color="#27272a" />
            <Controls className="!bg-zinc-900 !border-zinc-800 !text-white [&>button]:!bg-zinc-900 [&>button]:!border-zinc-800 [&>button]:!text-zinc-200 hover:[&>button]:!bg-zinc-800" />
            <MiniMap
              nodeColor={(n) => {
                const cat = (n.data as any)?.category;
                if (cat === "hardware") return "#06b6d4";
                if (cat === "cloud") return "#f59e0b";
                if (cat === "database") return "#3b82f6";
                return "#10b981";
              }}
              className="!bg-zinc-900/90 !border-zinc-800 rounded-xl"
            />

            {/* Top Interactive Flow Filter Controls Panel */}
            <Panel position="top-left" className="m-4">
              <div className="p-1.5 rounded-xl bg-zinc-900/90 backdrop-blur-md border border-zinc-800 flex items-center gap-1.5 shadow-xl">
                <button
                  type="button"
                  onClick={() => setFilterMode("all")}
                  className={`px-3 py-1.5 rounded-lg text-xs font-semibold flex items-center gap-1.5 transition ${
                    filterMode === "all"
                      ? "bg-zinc-800 text-white shadow-sm"
                      : "text-zinc-400 hover:text-zinc-200"
                  }`}
                >
                  <ArrowLeftRight className="w-3.5 h-3.5 text-zinc-400" />
                  <span>All Flows (Bidirectional)</span>
                </button>

                <button
                  type="button"
                  onClick={() => setFilterMode("forward")}
                  className={`px-3 py-1.5 rounded-lg text-xs font-semibold flex items-center gap-1.5 transition ${
                    filterMode === "forward"
                      ? "bg-emerald-500/20 text-emerald-300 border border-emerald-500/30 shadow-sm"
                      : "text-zinc-400 hover:text-zinc-200"
                  }`}
                >
                  <ArrowRight className="w-3.5 h-3.5 text-emerald-400" />
                  <span>Forward: Telemetry & Events</span>
                </button>

                <button
                  type="button"
                  onClick={() => setFilterMode("backward")}
                  className={`px-3 py-1.5 rounded-lg text-xs font-semibold flex items-center gap-1.5 transition ${
                    filterMode === "backward"
                      ? "bg-amber-500/20 text-amber-300 border border-amber-500/30 shadow-sm"
                      : "text-zinc-400 hover:text-zinc-200"
                  }`}
                >
                  <ArrowLeft className="w-3.5 h-3.5 text-amber-400" />
                  <span>Backward: Commands (Tare/Buzzer)</span>
                </button>
              </div>
            </Panel>

            {/* Stage Column Guide Markers Panel */}
            <Panel position="bottom-left" className="m-4 hidden sm:block">
              <div className="px-3.5 py-2 rounded-xl bg-zinc-900/80 backdrop-blur-md border border-zinc-800 flex items-center gap-4 text-[11px] font-mono text-zinc-400">
                <span className="flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 rounded-full bg-cyan-400" />
                  <span>@nodes (ESP32)</span>
                </span>
                <span className="flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 rounded-full bg-amber-400" />
                  <span>@aws (IoT / Lambda / Dynamo)</span>
                </span>
                <span className="flex items-center gap-1.5">
                  <span className="w-2.5 h-2.5 rounded-full bg-emerald-400" />
                  <span>@flutterapp & Admin</span>
                </span>
                <span className="text-zinc-600">|</span>
                <span className="text-zinc-500">Click any card to inspect payloads</span>
              </div>
            </Panel>
          </ReactFlow>
        </div>

        {/* Sliding Subsystem Inspector Drawer */}
        {selectedNode && (
          <div className="w-96 h-full bg-zinc-950 border-l border-zinc-800 p-6 flex flex-col justify-between overflow-y-auto shrink-0 shadow-2xl animate-in slide-in-from-right duration-200">
            <div className="space-y-5">
              {/* Drawer Header */}
              <div className="flex items-center justify-between pb-3 border-b border-zinc-800">
                <div className="flex items-center gap-2">
                  <span className="text-xs font-mono font-bold px-2 py-0.5 rounded bg-zinc-900 text-zinc-300 border border-zinc-800">
                    {selectedNode.layer}
                  </span>
                  <span className="text-xs font-semibold text-zinc-400 uppercase tracking-wider">
                    {selectedNode.category}
                  </span>
                </div>
                <button
                  type="button"
                  onClick={() => setSelectedNode(null)}
                  className="p-1 rounded text-zinc-400 hover:text-white transition"
                >
                  <X className="w-4 h-4" />
                </button>
              </div>

              {/* Title & Description */}
              <div className="space-y-1">
                <h3 className="text-lg font-bold text-white">{selectedNode.title}</h3>
                <p className="text-xs text-zinc-400 leading-relaxed">{selectedNode.description}</p>
              </div>

              {/* Forward Role */}
              <div className="p-3.5 rounded-xl bg-emerald-950/20 border border-emerald-500/20 space-y-1">
                <div className="flex items-center gap-1.5 text-xs font-bold text-emerald-400">
                  <ArrowRight className="w-3.5 h-3.5" />
                  <span>Forward Telemetry Role</span>
                </div>
                <p className="text-[11px] text-zinc-300 leading-relaxed">
                  {selectedNode.forwardRole}
                </p>
                {selectedNode.sampleForwardPayload && (
                  <div className="mt-2 p-2 rounded bg-zinc-950 font-mono text-[10px] text-emerald-300 overflow-x-auto">
                    <pre>{selectedNode.sampleForwardPayload}</pre>
                  </div>
                )}
              </div>

              {/* Backward Role */}
              <div className="p-3.5 rounded-xl bg-amber-950/20 border border-amber-500/20 space-y-1">
                <div className="flex items-center gap-1.5 text-xs font-bold text-amber-400">
                  <ArrowLeft className="w-3.5 h-3.5" />
                  <span>Backward Command Role</span>
                </div>
                <p className="text-[11px] text-zinc-300 leading-relaxed">
                  {selectedNode.backwardRole}
                </p>
                {selectedNode.sampleBackwardPayload && (
                  <div className="mt-2 p-2 rounded bg-zinc-950 font-mono text-[10px] text-amber-300 overflow-x-auto">
                    <pre>{selectedNode.sampleBackwardPayload}</pre>
                  </div>
                )}
              </div>

              {/* Source Code Files in Project */}
              <div className="space-y-2 pt-2 border-t border-zinc-800">
                <span className="text-[11px] font-mono font-bold text-zinc-400 uppercase tracking-wider flex items-center gap-1.5">
                  <FileCode className="w-3.5 h-3.5 text-cyan-400" />
                  <span>Key Project Source Files</span>
                </span>
                <div className="space-y-1">
                  {selectedNode.files.map((file) => (
                    <div
                      key={file}
                      className="p-2 rounded-lg bg-zinc-900 border border-zinc-800/80 font-mono text-[10px] text-zinc-300 truncate"
                    >
                      {file}
                    </div>
                  ))}
                </div>
              </div>
            </div>

            {/* Close Drawer Button */}
            <div className="pt-4 border-t border-zinc-800">
              <button
                type="button"
                onClick={() => setSelectedNode(null)}
                className="w-full py-2 rounded-xl bg-zinc-900 hover:bg-zinc-800 text-xs font-semibold text-zinc-300 transition"
              >
                Close Inspector
              </button>
            </div>
          </div>
        )}
      </div>
    </PageContainer>
  );
}

