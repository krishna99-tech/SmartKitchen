#include <SPI.h>
#include <Adafruit_GFX.h>
#include <Adafruit_ILI9341.h>
#include <WiFi.h>

// WiFi Credentials
const char* ssid = "COE IOT";
const char* password = "00000000";

// TFT Pins
#define TFT_MOSI 23
#define TFT_MISO 19
#define TFT_SCLK 18
#define TFT_CS   25
#define TFT_DC   22
#define TFT_RST  21

// Custom colors
#define BG_COLOR       0x0841  // dark navy background
#define HEADER_COLOR   0x02D5  // teal header
#define PANEL_COLOR    0x10A2  // dark slate panel
#define ACCENT_COLOR   ILI9341_CYAN
#define TEXT_COLOR     ILI9341_WHITE
#define LABEL_COLOR    0x7BEF  // light grey

Adafruit_ILI9341 tft(TFT_CS, TFT_DC, TFT_RST);

void setup() {

  Serial.begin(115200);

  SPI.begin(TFT_SCLK, TFT_MISO, TFT_MOSI, TFT_CS);

  tft.begin();
  tft.setRotation(1);

  // --- Draw background & layout ---
  drawLayout();

  // --- Connect to WiFi ---
  drawStatus("Connecting...", ILI9341_YELLOW);

  WiFi.mode(WIFI_STA);
  WiFi.begin(ssid, password);

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 40) {
    delay(500);
    Serial.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWiFi Connected");
    Serial.print("IP Address: ");
    Serial.println(WiFi.localIP());

    drawStatus("Connected", ILI9341_GREEN);
    drawIP(WiFi.localIP());
  } else {
    Serial.println("\nWiFi Connection Failed");
    drawStatus("WiFi Failed", ILI9341_RED);
    drawIP(IPAddress(0, 0, 0, 0));
  }
}

void loop() {
  // Nothing to do here
}

// ============================================================
//  Drawing helpers
// ============================================================

// Draw the static layout (header + panels + labels)
void drawLayout() {

  // Full background
  tft.fillScreen(BG_COLOR);

  // Header bar
  tft.fillRect(0, 0, 320, 45, HEADER_COLOR);
  tft.setTextSize(3);
  tft.setTextColor(TEXT_COLOR);
  tft.setCursor(15, 8);
  tft.print("ESP32 WiFi");

  // Status panel
  tft.fillRoundRect(10, 60, 300, 50, 8, PANEL_COLOR);
  tft.setTextSize(1);
  tft.setTextColor(LABEL_COLOR);
  tft.setCursor(20, 68);
  tft.print("STATUS");

  // IP panel
  tft.fillRoundRect(10, 125, 300, 90, 8, PANEL_COLOR);
  tft.setTextColor(LABEL_COLOR);
  tft.setCursor(20, 133);
  tft.print("IP ADDRESS");
}

// Write status text inside the status panel
void drawStatus(const char* text, uint16_t color) {
  // Clear only the text area inside the status panel
  tft.fillRect(20, 82, 280, 24, PANEL_COLOR);
  tft.setTextSize(2);
  tft.setTextColor(color);
  tft.setCursor(20, 82);
  tft.print(text);
}

// Write IP address inside the IP panel
void drawIP(IPAddress ip) {
  // Clear only the text area inside the IP panel
  tft.fillRect(20, 155, 280, 40, PANEL_COLOR);
  tft.setTextSize(3);
  tft.setTextColor(ACCENT_COLOR);
  tft.setCursor(30, 160);
  tft.print(ip.toString());
}