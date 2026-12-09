# Flowly — Splash, Login & Register (Flutter)

A clean, ready-to-run Flutter app with three screens:

- **Splash screen** — animated logo intro, auto-navigates to Login after ~2.4s
- **Login screen** — email/password with validation, remember me, social login buttons (UI only), link to Register
- **Register screen** — full name/email/password/confirm with validation, terms checkbox, link back to Login
- **Home screen** — simple placeholder shown after a successful login/register, with logout

## Project structure

```
lib/
  main.dart                  # App entry point, sets up theme + splash as home
  theme/
    app_theme.dart           # Colors, text styles, input/theme config
  widgets/
    custom_text_field.dart   # Reusable labeled text field with password toggle
    primary_button.dart      # Reusable gradient button with loading state
  screens/
    splash_screen.dart
    login_screen.dart
    register_screen.dart
    home_screen.dart
pubspec.yaml
```

## Getting started

1. **Install Flutter** if you haven't already: https://docs.flutter.dev/get-started/install
2. **Unzip this project** and open the folder in your terminal.
3. Install dependencies:
   ```bash
   flutter pub get
   ```
4. Run the app on a connected device/emulator:
   ```bash
   flutter run
   ```

## Wiring up real authentication

Right now, both `_handleLogin()` (in `login_screen.dart`) and `_handleRegister()`
(in `register_screen.dart`) just simulate a network call with `Future.delayed`
and then navigate to `HomeScreen`. To connect real auth:

1. Replace the `Future.delayed(...)` block with your API call (e.g. using
   `http`, `dio`, or Firebase Auth).
2. On success, navigate to `HomeScreen` (or your real app) as already wired up.
3. On failure, show an error — e.g. with `ScaffoldMessenger.of(context).showSnackBar(...)`.

Example with Firebase Auth (after adding the `firebase_auth` package):

```dart
try {
  await FirebaseAuth.instance.signInWithEmailAndPassword(
    email: _emailController.text.trim(),
    password: _passwordController.text,
  );
  // navigate to home
} on FirebaseAuthException catch (e) {
  // show e.message in a SnackBar
}
```

## Customizing the design

All colors, gradients, and text styles live in `lib/theme/app_theme.dart` —
change `AppColors.primary` / `AppColors.secondary` to re-theme the whole app,
including the splash gradient and buttons.
