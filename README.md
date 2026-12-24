<div align="center">

  # 📚 Novelly

  **The All-In-One Communication & Collaboration Ecosystem for Writers, Publishers, & Cover Artists**

  [![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
  [![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-brightgreen?style=for-the-badge)](https://flutter.dev)
  [![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2F%20Modular-orange?style=for-the-badge)]()
  [![License](https://img.shields.io/badge/License-Showcase-blue?style=for-the-badge)](LICENSE)

  <br />

  [**📲 Download Latest Release APK**](https://github.com/samirkhan95/Novelly/releases/latest)

</div>

---

## 🌟 Overview & Problem Solved

**Novelly** is a modern Flutter mobile platform built specifically to streamline direct communication and creative collaboration between **Writers**, **Publishers**, and **Book Cover Artists**.

### 🔴 The Problem Before Novelly
Previously, creators in the literary ecosystem had to rely on manual, fragmented communication methods:
* **Writers** struggled to locate verified book cover designers and had to cold-email publishers without standardized guidelines.
* **Publishers** had no centralized portal to discover fresh writing talent or commission cover artists for upcoming releases.
* **Cover Artists** spent time hunting for client projects across unvetted social media platforms with no safety guarantees.
* Transactions and discussions occurred informally across unsecure channels, leading to communication delays, fraud risks, and unverified terms.

### 🟢 The Solution With Novelly
Novelly creates a centralized, highly secure platform where all three key stakeholders can seamlessly discover, evaluate, and communicate with each other:

* ✍️ **Writers** can easily find reputable **Publishers** to submit manuscripts and hire top **Cover Artists** for custom book covers.
* 🏢 **Publishers** can scout rising **Writers**, review manuscript submissions, and commission **Cover Artists** for their publication catalog.
* 🎨 **Cover Artists** can showcase their artwork portfolios, accept design commissions, and connect directly with both **Writers** and **Publishers**.
* 🔄 **Bidirectional Connectivity**: Every stakeholder can search and reach out to any other party vice versa in a structured environment with maximum safety, built-in measurements, and transparent project tracking.

---

## ⚙️ How Novelly Works

Novelly integrates reader discovery, direct messaging, dynamic portfolio showcases, and custom commission management into a single mobile workflow:

```
                      ┌─────────────────────────────────────────┐
                      │             NOVELLY PLATFORM            │
                      └────┬──────────────┬──────────────┬──────┘
                           │              │              │
            ┌──────────────┴──────┐ ┌─────┴──────┐ ┌─────┴──────────────┐
            ▼                     ▼ ▼            ▼ ▼                    ▼
     ┌──────────────┐     ┌──────────────┐ ┌──────────────┐    ┌─────────────────┐
     │   READERS    │     │   WRITERS    │ │ COVER ARTISTS│    │   PUBLISHERS    │
     └──────┬───────┘     └──────┬───────┘ └──────┬───────┘    └────────┬────────┘
            │                    │                │                     │
            ▼                    ▼                ▼                     ▼
    - Sample E-Reader     - Direct Chat    - Portfolio Gallery   - Scouting Hub
    - Book Discovery      - Hire Artists   - Design Commissions  - Manuscript Review
    - Genre Filtering     - Find Publisher - Connect with Writers - Hire Artists
```

### 1. Direct Stakeholder Communication Hub
* **Unified Direct Messaging (`ChatService` & `DirectChatScreen`)**: Built-in real-time chat allowing instant negotiation between authors, designers, and publishers without sharing external contact details.
* **Maximum Safety & Verified Profiles**: Secure profile verification (`LinkedProfile`) ensuring authentic identity checks and contract transparency.

### 2. Cover Design & Commission Marketplace
* **Artist Directory**: Cover designers publish visual portfolios, turnaround times, and pricing structures.
* **Custom Commission Engine (`CoverCommissionModal`)**: Authors and publishers send structured commission requests specifying book title, genre guidelines, reference image assets, and target deadlines.

### 3. Publisher Scouting & Submissions
* **Verified Directory**: Authors browse publishing houses, submission requirements, and active calls for manuscripts.
* **Publisher Management Dashboard (`PublisherDashboard`)**: Publishers organize incoming submissions, manage author contracts, and connect with cover design talent.

### 4. Reader Experience & E-Book Store
* **Interactive Sample E-Reader (`SampleReader`)**: Readers preview book excerpts with dynamic font sizing and dark/light modes.
* **Background Caching (`ResponseCache` & `AppPrefetch`)**: Instant response caching ensuring lag-free book catalog browsing.

---

## 📊 Core Data Models

### 1. Chat & Message Model (`ChatModel`)
Powers real-time direct messaging between Writers, Cover Artists, and Publishers.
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

### 2. Cover Artist Model (`CoverArtist`)
Defines designer listings, portfolios, and pricing tiers.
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

### 3. Commission Request Model (`CoverCommission`)
Tracks custom cover design workflows between clients and artists.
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

### 4. Book Model (`BookDetail`)
Represents published titles available in the marketplace.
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
}
```

---

## 🏗️ Project Architecture

```
lib/
├── auth/                       # Firebase Authentication, Login, Register, & Session Restoration
├── chat/                       # Real-Time Direct Messaging (Writers, Artists, & Publishers)
├── cover/                      # Cover Artist Directory, Portfolios, & Commission Workflow Modals
├── dummy_data/                 # UI Preview Repositories & Fallback Mock Data Tiers
├── main_page/                  # Core Navigation Bar, Discovery Engine, & Book Detail Screens
├── publisher/                  # Publisher Directory, Profile Pages, & Scouting Dashboards
├── reader/                     # Custom Sample E-Book Reader Engine
├── services/                   # Modular API Layer (BookApi, ContentApi, ProfileApi, Prefetch, Cache)
├── social/                     # Linked Profiles, Social Widgets, & Profile Pickers
├── theme/                      # Dynamic Material 3 NovellyThemeController & Color Palettes
├── widgets/                    # Reusable UI Skeletons, Custom Top Bars, & Component Library
├── firebase_options.dart       # Firebase Multi-Platform Config (Environment Injected)
└── main.dart                   # App Entry Point & Theme Controller Listener
```

---

## 🔒 Environment & Configuration

* **Environment Definitions**: Pass API base URL and parameters at runtime via `--dart-define=API_BASE_URL=<URL>`.
* **Firebase Credentials**: Uses `android/app/google-services.json` (git-ignored, template provided as `google-services.json.example`).

---

## 🚀 How to Setup and Run Locally

### 1. Prerequisites
* [Flutter SDK](https://flutter.dev) `^3.11.5`
* [Dart SDK](https://dart.dev)

### 2. Setup Google Services
```bash
cp android/app/google-services.json.example android/app/google-services.json
```

### 3. Run App
```bash
flutter pub get
```

---

## 👨‍💻 Author Profile

**Samir Khan**  
*Full-Stack Mobile & Software Engineer*

* **GitHub**: [@samirkhan95](https://github.com/samirkhan95)

---

## 📄 License & Showcase Terms

This project is released under the **Portfolio & Showcase License** — see the [LICENSE](LICENSE) file for details.
*Note: Published for portfolio showcase and architectural evaluation. Unauthorized commercial distribution is prohibited.*
