<div align="center">

  # 📚 Novelly

  **The Next-Generation Digital Publishing & Book Marketplace Ecosystem**

  [![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
  [![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-brightgreen?style=for-the-badge)](https://flutter.dev)
  [![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2F%20Modular-orange?style=for-the-badge)]()
  [![License](https://img.shields.io/badge/License-Showcase-blue?style=for-the-badge)](LICENSE)

  <br />

  [**📲 Download Latest Release APK**](https://github.com/samirkhan95/Novelly/releases/latest)

</div>

---

## 🌟 Overview & Vision

**Novelly** is a modern Flutter mobile ecosystem designed to connect **readers**, **independent authors**, **book cover designers**, and **publishers** into a single cohesive platform. 

In the traditional publishing industry, independent writers struggle to find vetted cover artists, readers face fragmented discovery channels, and publishers lack a centralized hub for scouting new manuscripts. Novelly bridges these gaps by combining e-reading capabilities, creative service marketplaces, real-time messaging, and publisher analytics into one application.

---

## ⚙️ How Novelly Works

Novelly operates across four distinct user roles, seamlessly linking their workflows:

```
                  ┌─────────────────────────────────────────┐
                  │                 NOVELLY                 │
                  └────┬──────────────┬──────────────┬──────┘
                       │              │              │
        ┌──────────────┴──────┐ ┌─────┴──────┐ ┌─────┴──────────────┐
        ▼                     ▼ ▼            ▼ ▼                    ▼
 ┌──────────────┐     ┌──────────────┐ ┌──────────────┐    ┌─────────────────┐
 │   READERS    │     │   WRITERS    │ │ COVER ARTISTS│    │   PUBLISHERS    │
 └──────┬───────┘     └──────┬───────┘ └──────┬───────┘    └────────┬────────┘
        │                    │                │                     │
        ▼                    ▼                ▼                     ▼
- Sample Reader       - Book Upload    - Portfolio Showcase  - Scouting Dashboard
- Genre Discovery     - Hire Artists   - Accept Commissions  - Submissions Review
- Offline Caching     - Direct Chat    - Direct Messaging    - Publisher Profile
```

### 1. Reader Discovery & E-Book Reading
* **Smart Catalog & Search**: Readers can filter titles by category, author, price, and popularity with local search caching (`LocalSearchCache`).
* **Interactive Sample Reader**: Custom text viewer (`SampleReader`) with adjustable typography, themes, and page navigation.
* **Prefetching & Response Caching**: Background caching (`ResponseCache` & `AppPrefetch`) for instant loading without latency.

### 2. Cover Design & Commission System
* **Artist Directory**: Cover designers present portfolios, sample artworks, pricing tiers, and turnaround times.
* **Custom Commission Modal**: Authors request custom cover art directly using `CoverCommissionModal`, submitting book titles, synopses, reference images, and budgets.
* **Status Tracking**: Artists and writers track active commissions through real-time state updates.

### 3. Publisher Scouting & Analytics
* **Publisher Directory**: Authors explore verified publishing houses, submission criteria, and featured catalogs.
* **Dashboard Analytics**: Publishers monitor author submissions, manuscript metrics, and talent inquiries via `PublisherDashboard`.

### 4. Real-Time Communication & Social Hub
* **Direct Messaging**: In-app real-time messaging system (`ChatService` & `DirectChatScreen`) allowing direct negotiation between writers, artists, and publishers.
* **Unified Profile System**: Integrated social links (`LinkedProfile`), author bio pages, and portfolio showcases.

---

## 📊 Core Data Models & Schemas

### 1. Book Model (`BookDetail`)
Represents publication items in the catalog.
```dart
class BookDetail {
  final String id;
  final String title;
  final String authorName;
  final String synopsis;
  final String? coverImageUrl;
  final double rating;
  final String category;
  final String? sampleText;
  final double? price;
}
```

### 2. Cover Artist Model (`CoverArtist`)
Defines cover designer profiles and marketplace listings.
```dart
class CoverArtist {
  final String uid;
  final String name;
  final String bio;
  final List<String> portfolioUrls;
  final double rating;
  final double startingPrice;
  final String turnaroundTime;
}
```

### 3. Chat & Message Model (`ChatModel`)
Handles messaging state between users.
```dart
class ChatModel {
  final String chatId;
  final String senderId;
  final String receiverId;
  final String lastMessage;
  final DateTime timestamp;
  final bool isRead;
}
```

### 4. Commission Model (`CoverCommission`)
Tracks custom cover design orders.
```dart
class CoverCommission {
  final String id;
  final String writerUid;
  final String artistUid;
  final String bookTitle;
  final String requirements;
  final String status; // 'pending', 'accepted', 'completed'
}
```

---

## 🏗️ Project Architecture

```
lib/
├── auth/                       # Firebase Authentication, Login, Register, & Session Restoration
├── chat/                       # Real-Time Direct Messaging, Chat Models, & Chat Services
├── cover/                      # Cover Artist Directory, Design Forms, & Commission Workflow Modals
├── dummy_data/                 # UI Preview Repositories & Fallback Mock Data Tiers
├── main_page/                  # Core Navigation Bar, Discovery Engine, & Book Detail Screens
├── publisher/                  # Publisher Directory, Profile Pages, & Analytics Dashboards
├── reader/                     # Custom Sample E-Book Reader Engine
├── services/                   # Modular API Layer (BookApi, ContentApi, ProfileApi, Prefetch, Cache)
├── social/                     # Linked Profiles, Social Widgets, & Profile Pickers
├── theme/                      # Dynamic Material 3 NovellyThemeController & Color Palettes
├── widgets/                    # Reusable UI Skeletons, Custom Top Bars, & Component Library
├── firebase_options.dart       # Firebase Multi-Platform Config (Environment Injected)
└── main.dart                   # App Entry Point & Theme Controller Listener
```

---

## 🔒 Security & Environment Configuration

To keep API keys and secrets safe:
* **No hardcoded API keys** are committed to version control.
* **Firebase Configuration**: Handled via `android/app/google-services.json` (git-ignored) or `--dart-define` parameters for Web builds.
* **Backend Endpoint**: Configured at runtime via `--dart-define=API_BASE_URL=<URL>`.

---

## 🚀 How to Setup and Run Locally

### 1. Prerequisites
* [Flutter SDK](https://flutter.dev) `^3.11.5`
* [Dart SDK](https://dart.dev)
* Android Studio / VS Code

### 2. Environment Setup
Create `android/app/google-services.json` from the provided template:
```bash
cp android/app/google-services.json.example android/app/google-services.json
```
*(Replace `YOUR_FIREBASE_API_KEY_HERE` with your Firebase project credentials)*

### 3. Installation & Run
```bash
# Get dependencies
flutter pub get

# Run application with backend environment definition
flutter run --dart-define=API_BASE_URL=https://novelly-master.onrender.com
```

### 4. Building Release APK
```bash
flutter build apk --release --dart-define=API_BASE_URL=https://novelly-master.onrender.com
```

---

## 👨‍💻 Author Profile

**Samir Khan**  
*Full-Stack Mobile & Software Engineer*

* **GitHub**: [@samirkhan95](https://github.com/samirkhan95)

---

## 📄 License & Showcase Terms

This project is released under the **Portfolio & Showcase License** — see the [LICENSE](LICENSE) file for details.  
*Note: This repository is published for portfolio showcase and educational architecture review. Unauthorized commercial distribution is strictly prohibited.*
