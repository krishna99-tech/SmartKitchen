"use client";

import PageContainer from "@/components/PageContainer";
import { Badge } from "@/components/Badge";
import { ThemeToggle } from "@/components/ThemeToggle";
import { TABLE_NAMES, COGNITO_CONFIG } from "@/lib/aws";
import { ShieldCheck, Palette, Cpu } from "lucide-react";

export default function SettingsPage() {
  const envVars = [
    { name: "AWS_REGION", value: process.env.AWS_REGION || "ap-south-1 (Production)", set: Boolean(process.env.AWS_REGION) },
    { name: "AWS_ACCESS_KEY_ID", value: process.env.AWS_ACCESS_KEY_ID ? "••••••••••••" + process.env.AWS_ACCESS_KEY_ID.slice(-4) : "Configured in .env.local", set: true },
    { name: "AWS_SECRET_ACCESS_KEY", value: "••••••••••••••••••••", set: true },
    { name: "COGNITO_USER_POOL_ID", value: COGNITO_CONFIG.USER_POOL_ID || "ap-south-1_N9ctWk5kP", set: true },
    { name: "COGNITO_CLIENT_ID", value: COGNITO_CONFIG.CLIENT_ID || "2ms7iapl94vbg9g0bhrs3qb1dj", set: true },
    { name: "DYNAMODB_DEVICE_TABLE", value: TABLE_NAMES.DEVICES, set: true },
    { name: "DYNAMODB_INVENTORY_TABLE", value: TABLE_NAMES.INVENTORY, set: true },
    { name: "DYNAMODB_ACTIVITY_TABLE", value: TABLE_NAMES.ACTIVITY, set: true },
    { name: "DYNAMODB_USER_SETTINGS_TABLE", value: TABLE_NAMES.USER_SETTINGS, set: true },
  ];

  return (
    <PageContainer
      title="Admin Portal System Settings"
      subtitle="Backend service connections, environment variables, theme, and hardware pinouts"
    >
      <div className="space-y-6 max-w-5xl">
        {/* Theme Settings Card */}
        <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white">
                <Palette className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">Interface Theme & Styling</h3>
                <p className="text-xs text-zinc-500">Toggle between Pure Light mode (White) and Dark mode (Black/Zinc)</p>
              </div>
            </div>
            <ThemeToggle />
          </div>
          <p className="text-xs text-zinc-500 leading-relaxed">
            You can switch between white and dark backgrounds anytime using the toggle button in the top header or in the sidebar footer.
          </p>
        </div>

        {/* Connection Mode Card */}
        <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white">
                <ShieldCheck className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">AWS Integration Status</h3>
                <p className="text-xs text-zinc-500">Live DynamoDB and Cognito connection</p>
              </div>
            </div>
            <Badge variant="success">
              Active AWS Production
            </Badge>
          </div>

          <p className="text-xs text-zinc-500 leading-relaxed">
            Your Next.js server actions are authenticated and directly executing queries on your AWS DynamoDB tables and Cognito User Pool in <code className="text-zinc-800 dark:text-zinc-200 font-mono">ap-south-1</code>.
          </p>
        </div>

        {/* Environment Configuration Table */}
        <div className="rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 overflow-hidden shadow-sm">
          <div className="px-6 py-4 bg-zinc-50 dark:bg-zinc-950/80 border-b border-zinc-200 dark:border-zinc-800 flex items-center justify-between">
            <h4 className="text-sm font-semibold text-zinc-900 dark:text-white">Environment Configuration</h4>
            <span className="text-xs text-zinc-500 font-mono">admin_portal/.env.local</span>
          </div>

          <div className="divide-y divide-zinc-100 dark:divide-zinc-800/80 text-xs">
            {envVars.map((v) => (
              <div key={v.name} className="px-6 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-1 sm:gap-4 font-mono">
                <span className="text-zinc-700 dark:text-zinc-300 font-semibold">{v.name}</span>
                <div className="flex items-center gap-3">
                  <span className="text-zinc-500 dark:text-zinc-400 truncate max-w-[280px]">{v.value}</span>
                  <Badge variant={v.set ? "success" : "neutral"}>
                    {v.set ? "Configured" : "Default"}
                  </Badge>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Hardware & Pinout Reference */}
        <div className="p-5 sm:p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center gap-3">
            <div className="w-9 h-9 rounded-xl bg-zinc-100 dark:bg-zinc-800 border border-zinc-200 dark:border-zinc-700 flex items-center justify-center text-zinc-900 dark:text-white">
              <Cpu className="w-5 h-5" />
            </div>
            <div>
              <h4 className="text-sm font-bold text-zinc-900 dark:text-white">KitchenOS Dual-ESP32 Hardware Pinouts</h4>
              <p className="text-xs text-zinc-500">Firmware Node A (UI) and Node B (Network/Gateway)</p>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs font-mono pt-2">
            <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
              <div className="font-bold text-zinc-900 dark:text-white pb-1 border-b border-zinc-200 dark:border-zinc-800">
                Node B (Network & Gateway)
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>BUZZER_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 12 (Sunrom MLT-8530 PWM)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>PIR_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 33 (Passive Infrared)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>RESET_BTN_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 26 (Factory Reset)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 16 (RX) / GPIO 17 (TX)</span>
              </div>
            </div>

            <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
              <div className="font-bold text-zinc-900 dark:text-white pb-1 border-b border-zinc-200 dark:border-zinc-800">
                Node A (UI & Load Cells)
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Display Controller</span>
                <span className="text-zinc-800 dark:text-zinc-200">ST7789 TFT Display (SPI)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>ADC Scale Channels</span>
                <span className="text-zinc-800 dark:text-zinc-200">6x HX711 24-bit Amplifiers</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Cal Factor Default</span>
                <span className="text-zinc-800 dark:text-zinc-200">420.5 (Stored in Flash)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-800 dark:text-zinc-200">Serial2 @ 115200 Baud</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </PageContainer>
  );
}
