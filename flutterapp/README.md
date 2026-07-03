# KitchenOS - Smart Kitchen Management App 🍎 Minimalist Cupertino Edition

Welcome to **KitchenOS**, a beautifully designed Smart Kitchen companion application built with Flutter. This app seamlessly blends a stunning native Apple-inspired UI/UX with high-performance state management to track your kitchen inventory, health metrics, and grocery needs.

---

## 🎨 Theme & Design Language

The application is built entirely on a **Cupertino Minimalist** design system.

**Core Aesthetics:**
- **Monochrome Foundation:** Pure whites, deep true blacks, and subtle greys provide maximum contrast and legibility.
- **Vibrant Accent:** A single **Apple Blue** accent color is used to denote interactivity and draw the eye to critical information.
- **Glassmorphism:** Widespread use of frosted glass (`BackdropFilter` with heavy blurs) mimics the native iOS Control Center feel.
- **Typography:** Fully integrated with `Inter` (a clean, highly legible geometric sans-serif that closely mimics Apple's SF Pro) for a crisp, native reading experience.

---

## 📱 Navigation & Architecture (Tabs)

The main application is built around a bottom navigation shell (`MainShell`) that hosts 5 primary tabs:

1. **Home Tab (`home_tab.dart`):** The primary dashboard. Features a time-of-day personalized greeting (with a delightful shimmer micro-animation), a Quick Stats overview (Today, Week, Cooking, Refills), and high-level inventory cards.
2. **Inventory Tab (`inventory_tab.dart`):** Detailed breakdown of all connected sensors and materials. Shows live weights, stock percentages, and capacity limits.
3. **Health Tab (`health_tab.dart`):** Focuses on dietary and consumption limits. Tracks material usage against configured weekly health goals.
4. **Activity Tab (`activity_tab.dart`):** A chronological feed of all kitchen events.
5. **Profile/Settings Tab (`profile_tab.dart`):** User management, device switching, app preferences (Light/Dark mode), and logout functionality.

---

## 🖥️ Screens

Outside of the main tabs, the application features several dedicated screens:

- **AuthScreen:** Handles user authentication.
- **OnboardingScreen:** Welcomes new users.
- **RootScreen:** The entry point determining Auth vs Main app state.
- **DeviceSetupScreen:** Allows users to map physical device sensors to specific materials.
- **TareSyncScreen:** Utility screen for zeroing physical scales.
- **NotificationsScreen:** Centralized inbox for alerts (Low Stock, Health Limits Exceeded).
- **MaterialAnalysisScreen:** Deep-dive screen for specific materials, showing consumption graphs and AI predictions.

---

## 🧩 Reusable Widgets & Components

### Core UI Kit (`kit.dart` & `figma_components.dart`)
- **GlassCard:** A highly polished frosted glass card for overlay elements.
- **ShimmerBlock:** A loading placeholder with a smooth, native-feeling shimmer animation.
- **FigmaCard:** A flat, borderless card with high border radii (24px) for a soft, friendly look.
- **FigmaPrimaryButton:** Stadium-style button with solid Apple Blue fill.
- **LiquidBowl:** A dynamic, physics-based liquid fill animation used to represent material stock levels.

### Kitchen Specific Widgets (`kitchen_widgets.dart`)
- **QuickStatsRow:** Horizontally scrollable metrics (Used Today, Week, Cooking Sessions, Refills).
- **MaterialStockCard:** Clean, high-whitespace card displaying a single material's status.
- **EventTile & ShoppingTile:** Actionable list items with precise iconography and color-coded statuses.

---

## ⚙️ State Management
- **`KitchenStore`:** The central brain of the app managing real-time data streams (`Async<T>`), allowing instantaneous UI updates without blocking the thread.
