# CITU Roar

**Campus announcement board for Cebu Institute of Technology - University (CITU).**
"Roar" is about making the school's news loud and hard to miss.

---

## Project Overview

**Problem.** School announcements (exam schedules, class suspensions, events, club recruitment) get lost across group chats, bulletin boards, and word of mouth. Students miss important notices, and there is no single trusted place to read them.

**Intended users.**
- **Students** who read announcements, save important ones, and comment.
- **Administrators** (teachers or staff) who publish and manage announcements.

**Purpose.** CITU Roar is a mobile app that puts all campus announcements in one place, updates in real time, and notifies students of new posts.

## Project Objectives

- Give students one reliable place to read school announcements.
- Let administrators post, edit, and delete announcements from the app.
- Show urgent notices first so they are not missed.
- Let students discuss a notice through comments.
- Sync data in real time across devices using Firebase.
- Keep the interface simple and consistent using Material 3.

## Developer Information

| | |
|---|---|
| **Student Name** | JD Atienza |
| **Course** | CSIT284 - Platform-based Development (Mobile) |
| **Section** | _[YOUR SECTION HERE]_ |
| **School** | Cebu Institute of Technology - University |

## Features

**For students**
- Create an account and sign in with email and password (Firebase Authentication); name and student ID are saved to the profile
- Home screen with an urgent-notice banner, category grid, and recent posts
- Browse announcements by category (General, Exams, Events, Sports, Holidays, Clubs)
- Read full announcements
- Bookmark announcements and view them in the **Saved** tab
- Comment on announcements (delete your own comments)
- **Daily Orbs**: a daily four-puzzle sorting game (3 hearts per puzzle, collect 6 orbs to win)
- Error screen with a **Try again** button when announcements cannot be loaded

**For administrators** (accounts listed in the `admins` collection in Firestore)
- Post a new announcement (title, category, message, urgent switch)
- Edit or delete any announcement
- Delete any comment

**Real-time and notifications**
- Announcements and comments update live through Cloud Firestore
- Devices subscribe to the `announcements` push-notification topic (Android and iOS)

## Technology Stack

| Area | Technology |
|---|---|
| Framework / language | Flutter, Dart |
| UI | Material 3 |
| State management | Provider (`ChangeNotifier`) |
| Authentication | Firebase Authentication (email and password) |
| Database | Cloud Firestore |
| Push notifications | Firebase Cloud Messaging (`firebase_messaging`) |
| Firebase setup | `firebase_core`, FlutterFire CLI |
| Utilities | `intl` (date formatting) |
| Optional backend | Firebase Cloud Functions (Node.js), see `functions/index.js` |

## Installation and Setup Instructions

**Requirements:** Flutter SDK, Chrome (or an Android emulator / phone), and Git.
On Windows, turn on **Developer Mode** (Settings > For developers), which Flutter needs to build apps with plugins.

1. **Clone the repository**
   ```bash
   git clone https://github.com/MashiroXII/-CSIT284-Capstone-Atienza.git
   cd ./-CSIT284-Capstone-Atienza/capstone_atienza
   ```
2. **Install dependencies**
   ```bash
   flutter pub get
   ```
3. **Firebase credentials.** `lib/firebase_options.dart` and `android/app/google-services.json` are already included and point to the project `cit-roar`, so the app runs without extra setup. To use your own Firebase project instead:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Then, in the Firebase console, create a Cloud Firestore database, turn on **Email/Password** sign-in (Authentication > Sign-in method), and publish the rules in [`firestore.rules`](firestore.rules).
4. **Run the app**
   ```bash
   flutter run -d chrome
   ```
   or choose an Android emulator or phone with `flutter run`.
5. **Create an account.** On the sign-in screen choose **Create an account** and register. New accounts are students.
6. **Make an administrator (optional).** In the Firebase console copy the user's **User UID** (Authentication > Users). Then in Firestore create a collection named `admins` (lowercase) with a document whose **Document ID** is that UID and any field, for example `role` = `admin`. Sign out and back in, and the **New post** button appears.

On the first run, the app fills an empty database with 12 sample announcements.

## Screenshots

| | | |
|---|---|---|
| ![CITU Roar screen 1](screenshots/roar.png) | ![CITU Roar screen 2](screenshots/roar1.png) | ![CITU Roar screen 3](screenshots/roar2.png) |
| ![CITU Roar screen 4](screenshots/roar3.png) | ![CITU Roar screen 5](screenshots/roar4.png) | ![CITU Roar screen 6](screenshots/roar5.png) |
| ![CITU Roar screen 7](screenshots/roar6.png) | | |

## Application Architecture

**State management.** Three `ChangeNotifier` providers (via `provider`):
- `AuthProvider`: the Firebase Auth user, their profile, and whether they are an administrator
- `AnnouncementsProvider`: listens to Firestore, and handles add, edit, delete, and errors
- `FavoritesProvider`: bookmarked announcements

Screens only talk to the providers, so the data source can change without touching the UI.

**Navigation flow.**
`Login` > `Home / Saved` (bottom navigation) > `Category list` > `Announcement detail` (comments, admin edit/delete) · `Daily Orbs` > `Puzzle` · Admin: `New post` form.

**Database structure (Cloud Firestore).**
```
announcements/{id}
    title, body, categoryId, author, date, isUrgent
    comments/{id}
        text, authorUid, authorName, date
users/{uid}
    name, studentId, email, createdAt
admins/{uid}
    (any field; the document's existence makes the user an administrator)
```
Security rules (`firestore.rules`) let everyone read announcements, allow only administrators to create, edit, or delete them, and let users delete only their own comments.
Categories are fixed data stored in the app (`lib/data/dummy_data.dart`).

**Project structure.**
```
lib/
  daily_orbs/    Daily Orbs game (data + screens)
  data/          seed data and categories
  models/        Announcement, AnnouncementCategory, Comment
  providers/     auth, announcements, favorites
  screens/       login, home, categories, list, detail, saved, admin form
  services/      notification setup
  theme/         colors and Material 3 theme
  widgets/       cards, grid items, comments, error view
  firebase_options.dart
  main.dart
```

## Known Limitations

- **Administrators are added by hand.** There is no screen for promoting a user. The developer adds the user's UID to the `admins` collection in the Firebase console.
- **No password reset or email verification** yet, and anyone can register a student account.
- **Bookmarks and Daily Orbs progress** are kept in memory and reset when the app closes.
- **Daily Orbs** uses one fixed set of puzzles rather than a new set each day.
- **Push notifications** work on Android and iOS only (not web). Sending a notification automatically when an admin posts needs the Cloud Function in `functions/index.js`, which requires Firebase's Blaze plan. Otherwise notifications are sent from the Firebase console.
- Announcements are text only (no images or attachments).
- Categories cannot be edited from the app.

## Future Improvements

- Password reset, email verification, and managing administrators from inside the app
- Persistent bookmarks and Daily Orbs progress
- Daily Orbs puzzles that change each day
- Search and filtering, and an unread indicator
- Automatic push notifications through the Cloud Function
- Dark mode
- Image attachments and reactions on announcements
- Reporting and moderation tools for comments
