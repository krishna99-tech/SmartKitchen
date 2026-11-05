import { Header } from "@/components/Header";
import { Badge } from "@/components/Badge";
import { ThemeToggle } from "@/components/ThemeToggle";
import { isAwsConfigured, TABLE_NAMES, COGNITO_CONFIG } from "@/lib/aws";
import { Settings, ShieldCheck, Palette, Database, Cpu, Terminal } from "lucide-react";

export default function SettingsPage() {
  const envVars = [
    { name: "AWS_REGION", value: process.env.AWS_REGION || "ap-south-1 (Default)", set: Boolean(process.env.AWS_REGION) },
    { name: "AWS_ACCESS_KEY_ID", value: process.env.AWS_ACCESS_KEY_ID ? "••••••••••••" + process.env.AWS_ACCESS_KEY_ID.slice(-4) : "Not Configured", set: Boolean(process.env.AWS_ACCESS_KEY_ID) },
    { name: "AWS_SECRET_ACCESS_KEY", value: process.env.AWS_SECRET_ACCESS_KEY ? "••••••••••••••••••••" : "Not Configured", set: Boolean(process.env.AWS_SECRET_ACCESS_KEY) },
    { name: "COGNITO_USER_POOL_ID", value: COGNITO_CONFIG.USER_POOL_ID || "From SAM template.yaml", set: Boolean(COGNITO_CONFIG.USER_POOL_ID) },
    { name: "COGNITO_CLIENT_ID", value: COGNITO_CONFIG.CLIENT_ID || "From amplifyconfiguration.dart", set: Boolean(COGNITO_CONFIG.CLIENT_ID) },
    { name: "DYNAMODB_DEVICE_TABLE", value: TABLE_NAMES.DEVICES, set: true },
    { name: "DYNAMODB_INVENTORY_TABLE", value: TABLE_NAMES.INVENTORY, set: true },
    { name: "DYNAMODB_ACTIVITY_TABLE", value: TABLE_NAMES.ACTIVITY, set: true },
    { name: "DYNAMODB_USER_SETTINGS_TABLE", value: TABLE_NAMES.USER_SETTINGS, set: true },
  ];

  return (
    <div className="flex-1 flex flex-col">
      <Header
        title="Admin Portal System Settings"
        subtitle="Backend service connections, environment variables, theme, and hardware pinouts"
      />

      <main className="p-8 space-y-8 flex-1 max-w-5xl">
        {/* Theme Settings Card */}
        <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-purple-500/10 border border-purple-500/20 flex items-center justify-center text-purple-600 dark:text-purple-400">
                <Palette className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">Interface Theme & Styling</h3>
                <p className="text-xs text-zinc-500">Toggle between Light mode (White) and Dark mode (Onyx/Emerald)</p>
              </div>
            </div>
            <div className="flex items-center gap-3">
              <ThemeToggle />
            </div>
          </div>
          <p className="text-xs text-zinc-500 leading-relaxed">
            You can switch between white and dark backgrounds anytime using the toggle button in the top header or in the sidebar footer.
          </p>
        </div>

        {/* Connection Mode Card */}
        <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-emerald-500/10 border border-emerald-500/20 flex items-center justify-center text-emerald-600 dark:text-emerald-400">
                <ShieldCheck className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-base font-bold text-zinc-900 dark:text-white">AWS Integration Status</h3>
                <p className="text-xs text-zinc-500">Live DynamoDB and Cognito connection</p>
              </div>
            </div>
            <Badge variant={isAwsConfigured ? "success" : "warning"}>
              {isAwsConfigured ? "Active AWS Production" : "AWS Keys Required"}
            </Badge>
          </div>

          <p className="text-xs text-zinc-500 leading-relaxed">
            {isAwsConfigured
              ? "Your Next.js server actions are authenticated and directly executing queries on your AWS DynamoDB tables and Cognito User Pool."
              : "Please ensure AWS credentials and table names are configured in admin_portal/.env.local."}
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
              <div key={v.name} className="px-6 py-3.5 flex items-center justify-between font-mono">
                <span className="text-zinc-700 dark:text-zinc-300 font-semibold">{v.name}</span>
                <div className="flex items-center gap-3">
                  <span className="text-zinc-500 dark:text-zinc-400">{v.value}</span>
                  <Badge variant={v.set ? "success" : "neutral"}>
                    {v.set ? "Configured" : "Default"}
                  </Badge>
                </div>
              </div>
            ))}
          </div>
        </div>

        {/* Hardware & Pinout Reference */}
        <div className="p-6 rounded-2xl bg-white dark:bg-zinc-900/40 border border-zinc-200 dark:border-zinc-800 space-y-4 shadow-sm">
          <div className="flex items-center gap-3">
            <div className="w-9 h-9 rounded-xl bg-blue-500/10 border border-blue-500/20 flex items-center justify-center text-blue-500">
              <Cpu className="w-5 h-5" />
            </div>
            <div>
              <h4 className="text-sm font-bold text-zinc-900 dark:text-white">KitchenOS Dual-ESP32 Hardware Pinouts</h4>
              <p className="text-xs text-zinc-500">Firmware Node A (UI) and Node B (Network/Gateway)</p>
            </div>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs font-mono pt-2">
            <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
              <div className="font-bold text-emerald-600 dark:text-emerald-400 pb-1 border-b border-zinc-200 dark:border-zinc-800">
                Node B (Network & Gateway)
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>BUZZER_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 12 (Sunrom MLT-8530 PWM 2.7kHz)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>PIR_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 33 (Passive Infrared Presence)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>RESET_BTN_PIN</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 26 (Factory Reset Button)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-800 dark:text-zinc-200">GPIO 16 (RX) / GPIO 17 (TX)</span>
              </div>
            </div>

            <div className="p-4 rounded-xl bg-zinc-50 dark:bg-zinc-950 border border-zinc-200 dark:border-zinc-800 space-y-2">
              <div className="font-bold text-blue-600 dark:text-blue-400 pb-1 border-b border-zinc-200 dark:border-zinc-800">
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
                <span className="text-zinc-800 dark:text-zinc-200">197.85 (stored in EEPROM)</span>
              </div>
              <div className="flex justify-between text-zinc-500">
                <span>Inter-ESP UART</span>
                <span className="text-zinc-800 dark:text-zinc-200">Serial2 @ 115200 Baud</span>
              </div>
            </div>
          </div>
        </div>
      </main>
    </div>
  );
}
