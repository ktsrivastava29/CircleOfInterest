
# 🎉 CircleOfInterest — Event Planner App

CircleOfInterests is a cross-platform mobile app designed to help people **create, discover, and join community-driven events** based on shared interests.  
Whether it's a book club meetup, hobby workshop, study group, or any interest-based gathering — this app makes planning and participating in events effortless.

---

## 🚀 Project Idea

People often struggle to find events and meetups around their interests.  
CircleOfInterests makes it simple to:
- Create events  
- Browse events by category and location  
- Join events and RSVP  
- Communicate with organizers & attendees  
- Receive real-time notifications

---

## ✅ Tech Stack

| Purpose | Tech |
|---------|------|
| Frontend | Flutter (iOS & Android) |
| Backend | Supabase (Postgres, Auth, Realtime) |
| Notifications | Firebase Cloud Messaging |
| Maps | Google Maps API |
| State Management | BloC |

---

## 🎯 Features & Screens

### ✅ 1. Authentication
- Sign Up / Login (Email + Password, OAuth options)

---

### ✅ 2. Home Screen
- Discover upcoming events  
- Search & Filter by category, location, date  
- Event list with cards showing basic info

---

### ✅ 3. Event Details Screen
- Full event description  
- Date, Time, Location (with map preview)  
- Organizer contact  
- RSVP / Join Button  
- Attendee list (optional)  

---

### ✅ 4. Create Event Screen
- Title, Description, Date & Time  
- Location picker (Google Maps integration)  
- Category (Book Club, Workshop, etc.)  
- Privacy setting (Public / Private)

---

### ✅ 5. User Profile Screen
- View user info, past joined events  
- Edit Profile

---

### ✅ 6. Chat Screen
- Real-time chat between organizer and attendees  
- Group chat for events  

---

### ✅ 7. Notifications
- Push notifications for upcoming events  
- Event updates

---

## 🌐 Architecture Diagram

```

\[ Flutter Frontend ] ↔ \[ Supabase Backend (Postgres + Auth + Realtime) ]
↘
\[ Firebase Cloud Messaging ]

```

---

## 📋 Project Roadmap

### ✅ MVP (Minimum Viable Product)
- Authentication flow  
- Event creation & listing  
- Event detail view & RSVP  
- Basic user profile  
- Real-time chat using Supabase Realtime  

### ⚡ Next Steps
- Push notifications integration  
- Google Maps integration  
- Advanced filters (by distance, category)  
- Event rating & reviews  
- Polls & surveys  
- Payment integration (for paid events)

---

## 🤝 How to Contribute

We welcome contributors!  
Steps to contribute:
1. Fork the repo  
2. Clone it locally  
3. Setup Supabase project (https://supabase.io)  
4. Configure `.env` with your Supabase keys  
5. Create a new branch for your feature  
6. Make your changes → Commit → Push → Create Pull Request

👉 Join our community for support & collaboration:  
[Discord Channel](https://discord.gg/WZemvWQdJy)

---

## 📜 License

MIT License

---

## 💡 Contact

For questions or feature requests, join our Discord or create an issue.

---

🚀 Let’s build a community around shared passions! 🌟
---

## ▶️ Running locally

Requirements: Flutter (Dart ^3.9), Docker Desktop, and the Supabase CLI.

```bash
# 1. Start the local backend (Postgres, Auth, Realtime, Studio). Needs Docker running.
supabase start             # applies supabase/migrations on first start
supabase status           # prints API URL and keys (already the app defaults)

# 2. Run the app
flutter pub get
flutter run               # Windows, macOS, Linux, web, or Android/iOS device

# 3. Tests
flutter test test/app_ui_test.dart          # UI, no backend needed
flutter test test/integration               # live checks against the local stack
```

Sign up in the app to create a user (there is no shared demo account).
Stop the backend with `supabase stop`. Reset the local database with `supabase db reset`.

To use a hosted Supabase project instead, apply `supabase/migrations` in order to it and run:

```bash
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
             --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Architecture: screens → BLoCs/Cubits → `AppRepository` → `SupabaseAppRepository`.
Business rules that must hold for everyone (capacity, host-only cancel, notifications,
visibility of private events) live in SQL (RLS policies and triggers), not in the client.

### Project layout
```
lib/
  core/            theme, breakpoints, formatters, shared widgets
  data/            models, AppRepository interface, SupabaseAppRepository
  logic/           BLoCs / Cubits (auth, events, chat, notifications)
  config/routes/   go_router setup with auth redirects
  presentation/    screens and adaptive shell (bottom bar on phones, rail on desktop/web)
```

---

## 📱 Testing on a real Android phone (wireless debugging)

Needs Android 11+ with **Developer options** enabled, and the phone and PC on the same Wi-Fi.

1. On the phone: **Settings → Developer options → Wireless debugging** → turn it on.
2. Tap **Pair device with pairing code**. Note the pairing `IP:port` and the 6-digit code.
3. On the PC:
   ```bash
   adb pair <IP>:<PAIR_PORT> <6-digit-code>     # one time only
adb reverse tcp:54321 tcp:54321              # phone's 127.0.0.1:54321 -> this PC's local Supabase
   ```
4. Back on the phone's **Wireless debugging** screen, note the **IP address & Port** (a different port). Then:
   ```bash
   adb connect <IP>:<CONNECT_PORT>
   adb devices                                  # phone should show as "device"
   ```
5. Run the app on the phone:
   ```bash
   flutter devices                              # find the phone's id
   flutter run -d <device-id>
   ```

Notes:
- The connect port changes whenever wireless debugging restarts. If `adb devices` shows `offline`
  or nothing, run `adb kill-server && adb start-server` and connect again with the new port.
- Keep the phone unlocked and the Wireless debugging screen open during the first install.
- Pairing is kept after restart; only the connect port needs updating.

### Screenshots from the device

```bash
adb exec-out screencap -p > shot.png
```

Do not commit pairing codes or IP:port values.

---

## 🖼️ Screenshots (Android phone, Android 15)

| Login | Discover | Event details |
|---|---|---|
| ![Login](docs/screenshots/login.png) | ![Discover](docs/screenshots/home.png) | ![Event details](docs/screenshots/event-detail.png) |

| Group chat | Profile | Alerts | Host event |
|---|---|---|---|
| ![Chat](docs/screenshots/chat.png) | ![Profile](docs/screenshots/profile.png) | ![Alerts](docs/screenshots/alerts.png) | ![Create event](docs/screenshots/create-event.png) |

### Rebuilt app on Supabase (Android 15, debug build)

| Login (no demo hint) | Discover (live backend) | RSVP | Group chat (realtime) |
|---|---|---|---|
| ![Login](docs/screenshots/v2-login.png) | ![Discover](docs/screenshots/v2-discover.png) | ![RSVP](docs/screenshots/v2-event-rsvp.png) | ![Chat](docs/screenshots/v2-chat.png) |

### Known issues / next steps
- Email confirmation is on for the project; sign-up in the app asks you to confirm before login.
- Push notifications (FCM) are not wired yet; in-app alerts come from the database.
- Map card on event details is a placeholder until a Google Maps key is added.
- Event details status bar icons are dark over the orange header on some events.
