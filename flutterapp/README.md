# KitchenOS - Smart Kitchen Management App 🍳🚀

Welcome to **KitchenOS**, the ultimate enterprise-grade Smart Kitchen companion application built with Flutter. This app seamlessly blends a stunning UI/UX with a high-performance architecture, robust security, and deep native integrations.

---

## 🌟 Key Features & Integrations

Over the course of 8 intense development phases, this app has evolved into a production-ready powerhouse. Here are all the integrated features:

### 1. Modern UI/UX Architecture
* **Dark/Neon Aesthetic:** A unified, premium "Neon-Dark" theme utilizing custom color tokens (`kNeonViolet`, `kNeonCyan`) and the `Outfit` font family.
* **Responsive Layouts:** Utilizes `flutter_screenutil` to dynamically adapt the UI across all device sizes (phones, tablets, foldables).
* **Glassmorphism:** Custom `GlassCard` and `LiquidBowl` components that give the app a futuristic, translucent feel.
* **Optimized Scrolling:** Heavy lists (like the Activity Timeline) are powered by `SliverChildBuilderDelegate` and lazy-loading lists to ensure a buttery-smooth 120 FPS.

### 2. State Management & API
* **Provider Pattern:** Global state is managed efficiently via the `KitchenStore` and `Provider` architecture.
* **AWS Integration:** The `KApiClient` is configured to communicate securely with AWS endpoints, utilizing environment variables managed by `flutter_dotenv`.
* **Asynchronous Loading:** Uses robust `AsyncValue` patterns with localized `switch` statements to gracefully handle Loading, Error, and Empty states across all tabs.

### 3. Enterprise Security
* **Encrypted Storage:** Utilizes `flutter_secure_storage` for AES_GCM encrypted persistence of authentication tokens and sensitive user data.
* **Environment Secrets:** API keys and sensitive constants are abstracted securely into a `.env` file (ignored by version control).
* **Algorithm Migration:** Built-in safeguards for migrating users seamlessly through encryption cipher changes.

### 4. Testing & CI/CD Pipeline
* **GitHub Actions:** Fully integrated `.github/workflows/flutter.yml` CI/CD pipeline that automatically runs the linter and test suite on every push and pull request.
* **Unit Testing:** Comprehensive test suite validating critical utility functions (e.g., `formatWeight`, `fmtPct`).
* **Widget Testing:** Robust automated tests verifying the behavior and rendering of custom components (like `EmptyState`).

### 5. Production Polish & Error Handling
* **Native Splash Screens:** Configured via `flutter_native_splash` for a seamless, branded boot experience on iOS and Android.
* **Custom App Icons:** Branded launcher icons generated perfectly for all screen densities via `flutter_launcher_icons`.
* **Global Error Handler:** A custom `ErrorWidget.builder` prevents the dreaded "Grey Screen of Death" by catching fatal UI errors gracefully.
* **Image Caching:** Uses `cached_network_image` to aggressively cache remote assets for instant subsequent loads.

### 6. App Store Readiness (a11y & l10n)
* **Accessibility (a11y):** Core custom widgets are wrapped in `Semantics` tags to ensure flawless navigation for visually impaired users via TalkBack and VoiceOver.
* **Internationalization (l10n):** Fully integrated with `flutter_localizations` and `.arb` files, making the app instantly translatable to any language in the world.

### 7. Voice Assistant Integration (Deep Links)
* **Siri & Google Assistant:** Configured to capture OS-level voice commands (like *"Get Inventory"*) via deep links.
* **App Links Listener:** A background listener in `main.dart` captures custom URL schemes (`smartkitchen://voice/...`) to trigger specific actions within the app completely hands-free.

---

## 🛠 Tech Stack
- **Framework:** [Flutter](https://flutter.dev/) (Dart)
- **State Management:** `provider`
- **Security:** `flutter_secure_storage`, `flutter_dotenv`
- **Native Bridges:** `app_links`, `flutter_native_splash`, `flutter_launcher_icons`
- **Localization:** `flutter_localizations`
- **Testing:** `flutter_test`

## 🚀 Getting Started

### Prerequisites
- Flutter SDK 3.x
- Android Studio / XCode
- Ensure you have a valid `.env` file in the root directory.

### Installation
1. Clone the repository.
2. Run `flutter pub get` to install all dependencies.
3. *(Optional)* Run `flutter gen-l10n` to regenerate the localization strings.
4. Connect a physical device or start an emulator.
5. Run `flutter run`.

---
*Built with ❤️ for the Kitchen of the Future.*
