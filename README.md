<div align="center">

  # 📚 Novelly

  **The Next-Generation Digital Publishing & Book Marketplace Ecosystem**

  [![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
  [![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web-brightgreen?style=for-the-badge)](https://flutter.dev)
  [![Architecture](https://img.shields.io/badge/Architecture-Clean%20%2F%20Modular-orange?style=for-the-badge)]()
  [![License](https://img.shields.io/badge/License-Showcase-blue?style=for-the-badge)](LICENSE)

  <br />

  [**📲 Download Latest Release APK**](https://github.com/samirkhan95/novelly/releases/latest)

</div>

---

## 🌟 Overview

**Novelly** is a modern Flutter mobile ecosystem designed to connect readers, independent writers, book cover artists, and publishers into a unified digital platform. 

Whether you are a reader looking to discover captivating stories, a writer looking for professional cover designers, or a publisher scouting new literary talent, Novelly bridges the gap with high-performance networking, interactive e-reading, real-time messaging, and custom commission workflows.

---

## ✨ Key Features

### 📖 Reader & Book Marketplace
* **Dynamic Book Discovery**: Filter books by genres, authors, trending titles, and curated lists.
* **In-App Sample Reader**: Read book samples with custom typography, page navigation, and reader themes.
* **Offline Caching & Prefetching**: Smart background response caching (`ResponseCache` & `AppPrefetch`) for instant loading.

### 🎨 Cover Artist Marketplace
* **Artist Directory & Portfolios**: Browse cover artists, view gallery previews, and examine artist ratings.
* **Custom Commission System**: Interactive commission modal allowing authors to request custom book cover designs directly.
* **Design Showcase**: Manage design submissions and review active artist commissions in real-time.

### 🏢 Publisher Ecosystem
* **Publisher Profiles**: Verified publisher directories showcasing publishing guidelines, open submissions, and featured titles.
* **Publisher Dashboard**: Centralized dashboard for manuscript tracking, analytics, and author communications.

### 💬 Real-Time Messaging & Social Networking
* **Direct Messaging**: Dedicated real-time chat interface connecting authors, cover artists, and publishers.
* **Writer Profiles**: Interactive author pages showing published works, biography, and social links.

### 🔐 Security & Theme Engine
* **Firebase Authentication**: Secure authentication supporting Google Sign-In and local session restoration.
* **Material 3 Dynamic Theme**: Reactive theme switching (Light / Paper / Dark modes) using `NovellyThemeController`.

---

## 🏗️ Project Architecture

```
lib/
├── auth/                       # Firebase Auth, Login/Register screens, & Session restoration
├── chat/                       # Real-time direct messaging, chat models, & services
├── cover/                      # Cover artist directory, design forms, & commission modals
├── dummy_data/                 # Mock datasets and repository fallbacks for previewing UI
├── main_page/                  # Core navigation, discover screens, & book details
├── publisher/                  # Publisher directory, dashboards, & publisher profiles
├── reader/                     # Sample e-book reader widget with custom text formatting
├── services/                   # Modular API layer (BookApi, ContentApi, ProfileApi, Prefetch, Cache)
├── social/                     # Linked social profiles & profile selection widgets
├── theme/                      # Dynamic Material 3 theme controller & color schemes
├── widgets/                    # Reusable UI components, skeletons, & custom top bars
├── firebase_options.dart       # Firebase platform configuration
└── main.dart                   # Application entry point & theme initialization
```

---

## 💡 Code Highlights

### 1. Reactive Theme Engine (`NovellyThemeController`)
```dart
class NovellyThemeController extends ValueNotifier<NovellyThemeData> {
  NovellyThemeController._() : super(NovellyThemeData.light());
  static final NovellyThemeController instance = NovellyThemeController._();

  void toggleTheme() {
    value = value.isDark ? NovellyThemeData.light() : NovellyThemeData.dark();
  }
}
```

### 2. Modular API Layer & Response Caching (`BookApi`)
```dart
class BookApi {
  BookApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? const String.fromEnvironment('API_BASE_URL');

  final http.Client _client;
  final String _baseUrl;

  Future<BookDetail> fetchBookDetail(String bookId) async {
    final uri = _uri('/api/books/$bookId');
    final response = await _client.get(uri, headers: await _headers());
    // Parse response & update local cache
    return BookDetail.fromJson(jsonDecode(response.body));
  }
}
```

---

## 🚀 Getting Started Locally

### Prerequisites
* [Flutter SDK](https://flutter.dev/docs/get-started/install) (`^3.11.5`)
* [Dart SDK](https://dart.dev/get-started)
* Android Studio / VS Code with Flutter extension

### Installation & Run

1. **Clone the repository:**
   ```bash
   git clone https://github.com/samirkhan95/novelly.git
   cd novelly
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Run the app (with API Base URL defined):**
   ```bash
   flutter run --dart-define=API_BASE_URL=https://novelly-master.onrender.com
   ```

4. **Build Release APK:**
   ```bash
   flutter build apk --release --dart-define=API_BASE_URL=https://novelly-master.onrender.com
   ```

---

## 👨‍💻 Author Profile

**Samir Khan**  
*Full-Stack Mobile & Software Engineer*

* **GitHub**: [@samirkhan95](https://github.com/samirkhan95)

---

## 📄 License & Usage

This project is licensed under the **Portfolio & Showcase License** — see the [LICENSE](LICENSE) file for details.  
*Note: This repository is published for portfolio evaluation and educational demonstration. Unauthorized commercial distribution is strictly prohibited.*
