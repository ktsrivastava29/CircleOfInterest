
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

```bash
flutter pub get
flutter run            # any device: Android, iOS, Windows, macOS, Linux, web
flutter test           # widget/flow tests
```

Demo login: `demo@circle.app` / `password123`

The app currently runs on an in-memory repository (`lib/data/repositories/in_memory_app_repository.dart`)
seeded with sample events. Screens depend only on the `AppRepository` interface, so a Supabase-backed
implementation can be dropped in without touching UI code.

### Project layout
```
lib/
  core/            theme, breakpoints, formatters, shared widgets
  data/            models + repository interface and in-memory implementation
  logic/           BLoCs / Cubits (auth, events, chat)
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

### Known issues / next steps
- Map card on event details is a placeholder until a Google Maps key is added.
- Data is in-memory: sign-ins and new events reset on app restart (Supabase backend not wired yet).
- Event details status bar icons are dark over the orange header on some events.
