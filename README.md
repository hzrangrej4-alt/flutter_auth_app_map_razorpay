# HiddenBite

A full-featured Flutter food delivery and restaurant discovery application with user authentication, interactive OpenStreetMap location picking & delivery tracking, Razorpay payment integration, and a Google Apps Script backend.

## Features

- **Authentication & Account Management**
  - Animated splash screen with automatic session check
  - Login, registration, email verification, and forgot-password flows
  - Profile management, edit profile, and email updates
- **Restaurant Discovery & Ordering**
  - Browse popular restaurants, food categories, and promo banners
  - Search restaurants and menu items
  - Restaurant detail view with categorized menus, veg/non-veg indicators, and reviews
  - Favorites management
- **Cart, Coupons & Checkout**
  - Add/remove items and adjust quantities
  - Apply promo coupons
  - Saved delivery addresses
- **Interactive Maps & Location**
  - Pick delivery location on an interactive map (`flutter_map` + `latlong2`)
  - Current GPS location support (`geolocator`)
  - Live order tracking map view
- **Payments**
  - Razorpay checkout integration (`razorpay_web`) supporting Android, iOS, and Web
- **Orders**
  - Order history and real-time order tracking screen
- **Backend**
  - Serverless Google Apps Script (`backend/Code.gs`) connected via `lib/config.dart`

## Tech Stack

- **Framework:** Flutter (Dart SDK `>=3.0.0 <4.0.0`)
- **State & Storage:** `shared_preferences`
- **Networking:** `http`, `url_launcher`
- **Maps & Location:** `flutter_map`, `latlong2`, `geolocator`
- **Payments:** `razorpay_web`
- **Backend:** Google Apps Script (`backend/Code.gs`)

## Project Structure

```text
├── backend/
│   └── Code.gs                  # Google Apps Script backend
├── lib/
│   ├── config.dart              # Backend Web App URL configuration
│   ├── main.dart                # App entry point
│   ├── data/
│   │   └── delivery_data.dart   # Sample restaurants, menus, and banners
│   ├── models/                  # Data models (order, restaurant, picked_location)
│   ├── screens/                 # UI screens (auth, discover, checkout, tracking, profile)
│   ├── services/                # API, cart, favorites, location, payment, session
│   ├── theme/
│   │   └── app_theme.dart       # App colors and theming
│   └── widgets/                 # Reusable UI components (maps, cards, buttons, inputs)
└── pubspec.yaml
```

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>=3.0.0 <4.0.0`)
- A Google account (for deploying `backend/Code.gs` via Google Apps Script)
- A [Razorpay](https://razorpay.com/) account (for payment testing/live keys)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/<your-username>/<repo-name>.git
   cd <repo-name>
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure the Backend**
   - Open [Google Apps Script](https://script.google.com/) and create a new project.
   - Copy the contents of `backend/Code.gs` into the script editor.
   - Deploy as a **Web app** (**Deploy > New deployment > Web app**) and copy the `/exec` URL.
   - Paste the URL into `lib/config.dart` (`kApiUrl`).

4. **Run the app**
   ```bash
   flutter run
   ```
