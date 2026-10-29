# PRAKIRA Firebase & Push Notification Setup Guide

## 1. Overview
PRAKIRA uses Firebase Cloud Messaging (FCM) to deliver push notifications triggered by the Prediction Engine.

**The Alert Architecture Pipeline:**
```mermaid
flowchart TD
    A[FloodPrediction] --> B[AlertRuleService]
    B --> C[Alert Persistence]
    C --> D[NotificationDispatcher]
    D --> E[Device Tokens Retrieved]
    E --> F[Firebase Admin SDK]
    F --> G[Firebase Cloud Messaging]
    G --> H[Flutter Mobile Application]
```

This guide details how to configure the real Firebase environment required for the architecture to function end-to-end.

## 2. Firebase Project Creation
1. Open the [Firebase Console](https://console.firebase.google.com/).
2. Create or select the PRAKIRA Firebase project.
3. Enable Cloud Messaging in the project settings.
4. Register the Android application.
5. Register the iOS application.

**Important:** You MUST use the exact application identifiers already configured in the PRAKIRA source code:
- **Android Package Name:** `com.floodguardian.flood_guardian`
- **iOS Bundle Identifier:** `com.floodguardian.floodGuardian`

## 3. Android Setup
1. After registering the Android app (`com.floodguardian.flood_guardian`) in the Firebase Console, download the `google-services.json` file.
2. Place the file precisely at:
   `mobile/android/app/google-services.json`
3. Ensure the Google Services Gradle plugin is active (already configured in Sprint 9E.43).
4. Run the following commands to verify:
   ```bash
   flutter pub get
   flutter build apk --debug
   ```

## 4. iOS Setup
1. After registering the iOS app (`com.floodguardian.floodGuardian`) in the Firebase Console, download the `GoogleService-Info.plist` file.
2. Place the file precisely at:
   `mobile/ios/Runner/GoogleService-Info.plist`
3. Open `mobile/ios/Runner.xcworkspace` in Xcode.
4. Ensure `GoogleService-Info.plist` is added to the `Runner` target.
5. In Xcode, configure APNs (Apple Push Notification service):
   - Under **Signing & Capabilities**, add **Push Notifications**.
   - Add **Background Modes** and enable **Remote notifications**.

> [!WARNING]
> iOS push notifications strictly require a physical iOS device and proper APNs configuration (Keys or Certificates) linked in your Firebase project settings.

## 5. Backend Firebase Admin SDK Setup
To authorize the backend to send messages, you must provide a Firebase Service Account key.

1. Open **Firebase Project Settings** -> **Service Accounts**.
2. Click **Generate new private key** and download the JSON file.
3. Store the JSON credential **OUTSIDE** the Git repository or in a secure secrets manager.
4. Configure your backend `.env` file:
   ```properties
   FIREBASE__ENABLED=true
   FIREBASE__CREDENTIALS_PATH=/absolute/secure/path/prakira-firebase-adminsdk.json
   ```

## 6. Environment Security
> [!CAUTION]
> NEVER commit Firebase Admin SDK credentials into version control!

The project's `.gitignore` explicitly blocks `*firebase-adminsdk*.json` and `firebase-service-account.json`. Never bypass these rules. Treat the Firebase Admin JSON as a production-level secret, because it grants total administrative control over your Firebase project.

## 7. Device Registration Flow
When a user logs in, the PRAKIRA architecture handles token generation automatically:

1. User authenticates successfully.
2. The JWT Session is established.
3. The Flutter application requests Firebase Messaging Permission.
4. An FCM Token is retrieved from the Firebase SDK.
5. A `POST /api/v1/devices/register` request is made.
6. **Security Check:** The backend ignores any `user_id` sent by the client. It extracts the true User Identity directly from the JWT `SecurityContext`.
7. The Device Token is persisted in the PostgreSQL database.

## 8. End-to-End Manual Verification
To manually verify that everything works:

### Backend Checks
- [ ] PostgreSQL is running.
- [ ] Alembic migrations are applied.
- [ ] Firebase Admin credentials are configured securely.
- [ ] `FIREBASE__ENABLED=true` is set.
- [ ] Backend starts up successfully.

### Mobile Checks
- [ ] `firebase_core` and `firebase_messaging` are installed.
- [ ] `google-services.json` is placed correctly.
- [ ] `GoogleService-Info.plist` is placed correctly (for iOS).
- [ ] Notification permissions are granted by the user.
- [ ] The device receives an FCM token.
- [ ] The device token registration API succeeds.

### Push Delivery Flow
- [ ] Trigger a Prediction that breaches an Alert Rule threshold.
- [ ] The Alert Rule evaluates and generates an Alert.
- [ ] The Alert is successfully persisted in PostgreSQL.
- [ ] `NotificationDispatcher` executes automatically.
- [ ] The FCM send operation succeeds in the backend logs.
- [ ] The Mobile device receives the notification (foreground or background).
- [ ] Tapping the notification routes the user to the Alert details.
