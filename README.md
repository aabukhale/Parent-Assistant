
# Mamily – Parent Assistant

A smart family management and parental control mobile application designed to help parents create a safer, healthier, and more balanced digital environment for their children.

Mamily connects parents and children through two dedicated experiences within a single Flutter application, combining parental controls, daily routines, rewards, family communication, and child safety features.

---

## Overview

Mamily aims to go beyond traditional parental control applications by encouraging healthy digital habits, independence, responsibility, and positive communication between parents and children.

The application supports Arabic, English, and Hebrew, including RTL layouts.

## Features

### Parent Experience

- Family dashboard with individual child summaries.
- Child profile management.
- Screen time monitoring and management.
- Daily screen time limits.
- Application and content restrictions.
- Daily tasks and routine management.
- Rewards and points management.
- Family challenges and shared activities.
- Child location and safety features.
- Extra screen time request management.
- Notifications and family activity updates.

### Child Experience

- Personalized dashboard with a friendly bear mascot.
- Daily tasks and activities.
- Interactive daily routines.
- Screen time usage overview.
- Extra screen time requests.
- Points and rewards system.
- Personal achievements and goals.
- Family communication and quick check-ins.
- Mood tracking and emotional check-ins.
- Family challenges.
- SOS emergency assistance.

## Upcoming Features

- Educational games.
- Memory and puzzle games.
- Mathematics and learning challenges.
- Age-appropriate game recommendations.
- Parental management of game permissions.
- Daily gaming time limits.
- AI-powered learning and parenting assistance.
- Advanced achievement and progress tracking.

## Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile development |
| Dart | Programming language |
| Riverpod | State management |
| Dio | HTTP requests and API integration |
| Laravel | Backend REST API |
| Firebase | Notifications and cloud services |
| Secure Storage | Secure authentication token storage |
| Material Design | User interface components |
| Git & GitHub | Version control |

## Application Architecture

The frontend follows a feature-based architecture to improve maintainability, scalability, and separation of concerns.

    my_app/
    ├── android/
    ├── ios/
    ├── assets/
    ├── lib/
    │   ├── core/
    │   │   ├── localization/
    │   │   ├── theme/
    │   │   └── widgets/
    │   ├── features/
    │   │   ├── auth/
    │   │   ├── dashboard/
    │   │   ├── device_rules/
    │   │   ├── family_hub/
    │   │   ├── kid/
    │   │   ├── profile/
    │   │   ├── rewards/
    │   │   ├── safety/
    │   │   └── screen_time/
    │   ├── l10n/
    │   └── main.dart
    └── pubspec.yaml

## API Integration

The Flutter frontend communicates with a Laravel backend through RESTful APIs.

Key integrations include:

- Authentication and session management.
- Parent and child account management.
- Screen time synchronization.
- Device status and policy synchronization.
- Tasks, routines, and achievements.
- Rewards and extra time requests.
- Safety and location services.
- Notifications and family communication.

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Git
- Android Studio
- Xcode for iOS development
- A running Laravel backend

### Installation

Clone the repository:

```bash
git clone -b demo https://github.com/aabukhale/Parent-Assistant.git
```

Navigate to the Flutter project:

```bash
cd Parent-Assistant/my_app
```

Install dependencies:

```bash
flutter pub get
```

Check the development environment:

```bash
flutter doctor
```

### Run on Android

Start an Android emulator and run:

```bash
flutter run -d emulator-5554 \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

### Run on iOS

Start the iOS Simulator:

```bash
open -a Simulator
```

Check available devices:

```bash
flutter devices
```

Run the application:

```bash
flutter run -d <ios-device-id> \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

### Backend Repository

The backend is maintained in a separate Laravel repository:

[Mamily Backend](https://github.com/mrazem-piscine/mamily)

Make sure the backend server is running before launching the frontend.

## Supported Languages

| Language | Direction |
|---|---|
| English | LTR |
| Arabic | RTL |
| Hebrew | RTL |

## Application Screenshots

### Parent Application

| Dashboard | Children | Screen Time |
|---|---|---|
| ![Dashboard](screenshots/parent-dashboard.png) | ![Children](screenshots/parent-children.png) | ![Screen Time](screenshots/parent-screen-time.png) |

### Child Application

| My Day | Rewards | Family |
|---|---|---|
| ![My Day](screenshots/child-home.png) | ![Rewards](screenshots/child-rewards.png) | ![Family](screenshots/child-family.png) |

| Profile | Screen Time | Daily Routines |
|---|---|---|
| ![Profile](screenshots/child-profile.png) | ![Screen Time](screenshots/child-screen-time.png) | ![Routines](screenshots/child-routines.png) |

## UI/UX Design

Mamily provides two distinct but visually connected experiences:

- A clean and organized interface for parents.
- A playful, friendly, and accessible interface for children.
- Soft lavender colors and rounded components.
- Interactive illustrations and visual feedback.
- Consistent navigation and multilingual layouts.

## Security and Privacy

The application is designed with child safety and privacy in mind.

- Secure authentication token storage.
- Role-based parent and child experiences.
- Parent-managed permissions and restrictions.
- Device capability and permission checks.
- Controlled access to child-related information.

Device-level parental control capabilities depend on the operating system, device configuration, and granted permissions.

## Code Quality

Run static analysis:

```bash
flutter analyze
```

Format the source code:

```bash
dart format lib
```

Run available tests:

```bash
flutter test
```

## Project Status

Active Development

The core parent and child experiences are implemented, with ongoing improvements to device management, synchronization, user experience, and educational features.

## Developer

**Anwar Aloyoun Abu Khaled**

Software Engineer | Flutter & Full-Stack Development

- GitHub: [aabukhale](https://github.com/aabukhale)

---

**Mamily — Building healthier digital habits, together.**
