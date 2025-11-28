# Verify App

A Flutter application that integrates with AutoVerify for identity verification. The app provides a complete signup and verification flow with real-time webhook event monitoring.

---

## AutoVerify Implementation

### AutoVerifyService

Located in `lib/services/autoverify_service.dart`, this service handles all communication with the AutoVerify API.

#### Key Components

```dart
class AutoVerifyService {
  static const String baseUrl = 'https://demo-autoverify.vercel.app';
  static const String configurationId = '2c9300ee-0910-453b-b9e6-cfa9993cc35f';
  static const String apiKey = 'ak_96fe2da5cda3d27105358e18d42c2da7782c111a8ad3456859a8c2c3830153d9';
}
```

#### Initiating a Verification Session

The `initiateVerificationSession` method creates a new verification session:

```dart
static Future<Map<String, dynamic>> initiateVerificationSession({
  required String firstName,
  required String middleName,
  required String lastName,
  required String email,
  required String phone,
  required String dateOfBirth,
  required String address,
  String? webhookUrl,
}) async
```

**Process:**
1. Converts date format from `yyyy-MM-dd` to `MM-dd-yyyy` (required by AutoVerify)
2. Constructs payload with user data and configuration ID
3. Sends POST request to `/api/v1/verification/sessions`
4. Includes `x-api-key` header for authentication
5. Returns session data including `verification_url` and `session_id`

**Request Payload:**
```json
{
  "configuration_id": "2c9300ee-0910-453b-b9e6-cfa9993cc35f",
  "redirect": "true",
  "user_data": {
    "first_name": "John",
    "middle_name": "Oluwatomiwa",
    "last_name": "Oladele",
    "email": "john@example.com",
    "phone": "09061811990",
    "date_of_birth": "05-23-2003",
    "address": "lagos state"
  },
  "webhook_url": "https://webhookapp.vercel.app/webhook/verification"
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "id": "session-uuid",
    "status": "initiated",
    "verification_url": "https://demo-autoverify.vercel.app/verify/unique-id",
    "customer_id": "customer-uuid",
    "expires_at": "2025-07-14T20:46:08.687+00:00"
  }
}
```

### Verification Flow

1. **User completes signup** → User data is stored in local database
2. **Verification screen** → User taps "Start Verification"
3. **API call** → `AutoVerifyService.initiateVerificationSession()` is called
4. **Session created** → Session ID and verification URL are received
5. **WebView opens** → User is redirected to verification URL in in-app browser
6. **Verification process** → User completes document upload and face verification
7. **Webhook notification** → AutoVerify sends event to webhook URL
8. **Status polling** → App polls webhook service for completion status
9. **Result display** → User sees verification result screen

---

## WebView Integration

### Overview

The WebView integration provides an in-app browser experience for the AutoVerify verification process. It handles camera permissions, media capture, and real-time verification status monitoring.

### Implementation Details

Located in `lib/screens/verification_webview_screen.dart`.

#### Key Features

1. **Camera Access**: Requests and manages camera/microphone permissions
2. **Platform-Specific Configuration**: Different settings for iOS (WebKit) and Android
3. **Media Streaming**: Enables inline media playback for camera feed
4. **Session Tracking**: Monitors verification session with session ID

#### WebView Initialization

```dart
Future<void> _initializeWebView() async {
  // 1. Request camera permissions
  await _requestPermissions();
  
  // 2. Configure platform-specific WebView
  late final PlatformWebViewControllerCreationParams params;
  if (WebViewPlatform.instance is WebKitWebViewPlatform) {
    // iOS Configuration
    params = WebKitWebViewControllerCreationParams(
      allowsInlineMediaPlayback: true,
      mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
    );
  } else if (WebViewPlatform.instance is AndroidWebViewPlatform) {
    // Android Configuration
    params = AndroidWebViewControllerCreationParams();
  }
  
  // 3. Create WebViewController
  final WebViewController controller =
      WebViewController.fromPlatformCreationParams(params);
  
  // 4. Configure settings
  controller
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..enableZoom(true)
    ..setBackgroundColor(Colors.white);
  
  // 5. Load verification URL
  controller.loadRequest(Uri.parse(verificationUrl));
}
```

#### Platform-Specific Settings

**iOS (WebKit):**
- `allowsInlineMediaPlayback: true` - Enables inline camera playback
- `mediaTypesRequiringUserAction: {}` - Allows camera access without user gesture

**Android:**
- `setMediaPlaybackRequiresUserGesture(false)` - Allows media playback without gesture

#### Permissions Handling

The app requests the following permissions:

**iOS (`Info.plist`):**
```xml
<key>NSCameraUsageDescription</key>
<string>This app needs access to your camera to verify your identity</string>
<key>NSMicrophoneUsageDescription</key>
<string>This app needs access to your microphone for identity verification</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to your photo library to upload identity documents</string>
```

**Android (`AndroidManifest.xml`):**
```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
```

#### Camera Streaming

The WebView is configured to:
- Enable JavaScript (required for `getUserMedia` API)
- Allow inline media playback
- Not require user gestures for media access
- Handle camera permissions automatically

This enables the AutoVerify website to:
- Access the device camera
- Stream video feed in real-time
- Capture photos for document verification
- Perform face verification with liveness detection

---

## Webhook Listening

### Overview

Since Flutter apps cannot directly receive HTTP POST requests (webhooks), the app uses a **polling mechanism** to check for verification status updates from the webhook service.

### Architecture

```
AutoVerify → Webhook Service → Polling → App
   ↓              ↓              ↓        ↓
Completes    Receives POST   Checks    Shows Result
Verification   Event         Status    & Navigates
```

### WebhookService

Located in `lib/services/webhook_service.dart`, this service provides methods to query webhook events:

```dart
class WebhookService {
  static const String baseUrl = 'https://webhookapp.vercel.app';
  
  // Get event by session ID
  Future<Map<String, dynamic>?> getEventBySessionId(String sessionId)
  
  // Get all events (for debugging)
  Future<List<Map<String, dynamic>>> getAllEvents()
  
  // Health check
  Future<bool> checkHealth()
}
```

### Polling Mechanism

The polling is implemented in `VerificationWebViewScreen`:

#### 1. **Polling Start**

```dart
void _startPolling() {
  // Start polling after 5 seconds to allow webview to load
  Future.delayed(const Duration(seconds: 5), () {
    if (mounted && widget.sessionId.isNotEmpty) {
      _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        _checkVerificationStatus();
      });
    }
  });
}
```

**Timing:**
- Initial delay: 5 seconds (allows WebView to load)
- Polling interval: 3 seconds
- Continues until verification completes or screen is disposed

#### 2. **Status Check**

```dart
Future<void> _checkVerificationStatus() async {
  // Prevent duplicate checks
  if (_isPolling || !mounted || _hasNavigated) return;
  
  // Fetch event from webhook service
  final event = await _webhookService.getEventBySessionId(widget.sessionId);
  
  if (event != null) {
    final result = VerificationResult.fromMap(event);
    
    if (result.isCompleted) {
      // Validate event is recent (not from previous session)
      if (_isRecentEvent(result)) {
        _handleVerificationComplete(result);
      }
    }
  }
}
```

#### 3. **Event Validation**

To prevent processing old events from previous sessions:

```dart
bool _isRecentEvent(VerificationResult result) {
  if (result.completedAt == null) return false;
  
  try {
    final completedTime = DateTime.parse(result.completedAt!);
    // Only process events completed after session started
    return completedTime.isAfter(
      _sessionStartTime.subtract(const Duration(minutes: 1))
    );
  } catch (e) {
    return false;
  }
}
```

**Validation Logic:**
- Checks if `completedAt` timestamp exists
- Verifies event was completed after current session started
- Uses 1-minute buffer to account for clock differences
- Prevents processing stale events from previous verifications

#### 4. **Completion Handling**

When verification completes:

```dart
void _handleVerificationComplete(VerificationResult result) {
  // 1. Stop polling
  _pollingTimer?.cancel();
  _hasNavigated = true;
  
  // 2. Show banner notification
  _showVerificationBanner(result);
  
  // 3. Navigate to result screen
  _navigateToResultScreen(result);
}
```

**Banner Display:**
- Green banner for passed verification ✅
- Red banner for failed verification ❌
- Floating snackbar with icon and message
- 4-second display duration

**Navigation:**
- Replaces current screen with `VerificationResultScreen`
- Passes verification result data
- Prevents duplicate navigations with `_hasNavigated` flag

### Webhook Event Structure

Events received from the webhook service follow this structure:

```json
{
  "event_type": "verification_completed",
  "session_id": "session-uuid",
  "customer_id": "customer-uuid",
  "status": "passed",
  "completed_at": "2025-01-14T20:46:08.687+00:00",
  "verification_result": {
    "overall_score": 85,
    "matches": {
      "face_match": {"score": 95, "status": "matched"},
      "document_match": {"score": 90, "status": "matched"},
      "liveness_check": {"score": 100, "status": "matched"}
    }
  },
  "customer_data": {
    "id": "customer-uuid",
    "full_name": "John Oluwatomiwa Oladele",
    "email": "john@example.com",
    "phone": "09061811990",
    "status": "verified"
  }
}
```

### Error Handling

The polling mechanism includes error handling:

```dart
try {
  final event = await _webhookService.getEventBySessionId(widget.sessionId);
  // Process event...
} catch (e) {
  debugPrint('Error checking verification status: $e');
  // Continue polling on next interval
} finally {
  if (mounted && !_hasNavigated) {
    setState(() {
      _isPolling = false;
    });
  }
}
```

**Error Scenarios:**
- Network errors: Logged, polling continues
- Invalid session ID: Returns null, polling continues
- Service unavailable: Logged, polling continues
- Parse errors: Event ignored, polling continues

### Cleanup

Proper cleanup prevents memory leaks and duplicate navigations:

```dart
@override
void dispose() {
  _pollingTimer?.cancel();  // Stop polling
  _hasNavigated = true;      // Prevent navigation
  super.dispose();
}
```

---

## Project Structure

```
lib/
├── database/
│   └── database_helper.dart      # SQLite database operations
├── models/
│   ├── user.dart                 # User data model
│   ├── signup_data.dart          # Signup form data model
│   └── verification_result.dart  # Verification result model
├── screens/
│   ├── login_screen.dart
│   ├── signup_step1_screen.dart  # Personal information
│   ├── signup_step2_screen.dart  # Account information
│   ├── signup_step3_screen.dart  # Additional details
│   ├── verification_screen.dart   # Verification initiation
│   ├── verification_webview_screen.dart  # WebView with polling
│   ├── verification_result_screen.dart    # Result display
│   └── home_screen.dart
└── services/
    ├── autoverify_service.dart   # AutoVerify API integration
    └── webhook_service.dart      # Webhook polling service
```

---

## Setup Instructions

### Prerequisites

- Flutter SDK (3.9.2 or higher)
- Dart SDK
- iOS development: Xcode and CocoaPods
- Android development: Android Studio

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd verify_app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **iOS Setup**
   ```bash
   cd ios
   pod install
   cd ..
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

### Required Packages

```yaml
dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0              # Local database
  http: ^1.1.0                 # HTTP requests
  webview_flutter: ^4.4.2      # WebView
  webview_flutter_android: ^3.12.0
  webview_flutter_wkwebview: ^3.9.0
  permission_handler: ^11.1.0  # Camera permissions
  intl: ^0.19.0                # Date formatting
  path: ^1.8.3
```

---

## Configuration

### AutoVerify Configuration

Update in `lib/services/autoverify_service.dart`:

```dart
static const String baseUrl = 'https://demo-autoverify.vercel.app';
static const String configurationId = 'your-configuration-id';
static const String apiKey = 'your-api-key';
```

### Webhook Configuration

Update in `lib/services/webhook_service.dart`:

```dart
static const String baseUrl = 'https://webhookapp.vercel.app';
```

Update webhook URL in `lib/screens/verification_screen.dart`:

```dart
webhookUrl: 'https://webhookapp.vercel.app/webhook/verification'
```

### Polling Configuration

Adjust polling intervals in `lib/screens/verification_webview_screen.dart`:

```dart
// Initial delay before polling starts
Future.delayed(const Duration(seconds: 5), () { ... });

// Polling interval
Timer.periodic(const Duration(seconds: 3), (timer) { ... });
```

---

## Testing

### Testing AutoVerify Integration

1. Complete signup flow
2. Start verification
3. Complete document upload in WebView
4. Complete face verification
5. Verify webhook event is received
6. Verify result screen displays correctly

### Testing Webhook Polling

1. Start verification session
2. Check console logs for polling activity
3. Manually trigger webhook event (if testing)
4. Verify banner appears
5. Verify navigation to result screen

### Debugging

Enable debug logging:

```dart
// In verification_webview_screen.dart
debugPrint('Polling for session: ${widget.sessionId}');
debugPrint('Event received: $event');
```

---

## Troubleshooting

### Camera Not Working

- **Issue**: Camera feed not displaying in WebView
- **Solution**: 
  - Verify permissions are granted
  - Check iOS Info.plist has camera usage descriptions
  - Check Android manifest has camera permissions
  - Ensure WebView configuration allows inline media playback

### Webhook Not Detecting Completion

- **Issue**: Verification completes but app doesn't detect it
- **Solution**:
  - Check webhook service is accessible
  - Verify session ID is correct
  - Check polling is active (check console logs)
  - Verify event has `completedAt` timestamp
  - Check event timestamp is after session start time

### Duplicate Navigations

- **Issue**: App navigates to result screen multiple times
- **Solution**: 
  - Verify `_hasNavigated` flag is set correctly
  - Check polling timer is cancelled on navigation
  - Ensure dispose method sets `_hasNavigated = true`

---

## License

This project is licensed under the MIT License.
