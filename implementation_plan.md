# Zaroorat App Finalization Plan

This plan addresses all 7 issues raised, including UI fixes, Gemini AI integration, Google Maps tracking, and the new Agent Trace functionality for the hackathon judges.

## Proposed Changes

### 1. Fix Bookings Screen
- **`lib/services/firebase_service.dart`**: Update `streamUserBookings` to remove the `.where('userId')` filter that causes the missing index error, matching the requested query: `FirebaseFirestore.instance.collection('bookings').orderBy('createdAt', descending: true).snapshots()`.
- **`lib/screens/bookings_screen.dart`**: Update the empty state to show the specific message "No bookings yet! Book your first service now 🛠️" and add a "Find Services" button that switches the main tab back to the Home screen. Ensure `CircularProgressIndicator` shows while loading.

### 2. Add Messaging/Chat
- **`lib/screens/home_screen.dart`**: Add a chat icon (`Icons.chat_bubble_outline`) to the `AppBar`.
- **`lib/screens/chat_screen.dart` [NEW]**: Create a screen listing fake conversations (Ali AC Repair, Hassan Plumber) with the provided dummy data.
- **`lib/screens/conversation_screen.dart` [NEW]**: Create a detailed chat view with message bubbles distinguishing between user and provider messages.

### 3. Add Gemini AI Search
- **`lib/screens/home_screen.dart`**: Add a search bar at the top of the services tab specifically for AI Search.
- **Integration**: On search submission, show a loading state, call `GeminiService().parseUserRequest()`, then `GeminiService().rankProviders()`, and display the results below the search bar, including the specific ranking reason returned by Gemini.

### 4. Add Google Maps Tracking
- **`lib/screens/tracking_screen.dart` [NEW]**: Implement a tracking screen using `google_maps_flutter`. 
- **Map Features**: Include a blue marker for the user (Lat 24.8607, Lng 67.0011), a green marker for the provider (Lat 24.9189, Lng 67.0294), and a `Polyline` connecting them. Include a mock ETA and status display.
- **Routing**: Add a "Track" button to the Bookings Screen cards that navigates to this tracking screen.

### 5. Google Translate via Gemini
- **`lib/services/gemini_service.dart`**: Add a `translate(String text, String targetLanguage)` method.
- **`lib/screens/home_screen.dart` / `lib/screens/bookings_screen.dart`**: Since live API translation on every rebuild is extremely slow and expensive, I will implement a caching translation service or state provider that translates the key app strings once when the language is toggled, replacing the hardcoded `_t('En', 'Ur')` ternary operators where appropriate, as requested by the user. *(Open question below on implementation detail)*.

### 6. Add Agent Trace Panel
- **`lib/widgets/agent_trace_widget.dart` [NEW]**: Create a collapsible floating/bottom panel.
- **Features**: When collapsed, it will show "🤖 AI Agent Active". When expanded, it will display a list of the trace strings from `GeminiService().trace` with timestamps and green checkmarks.

### 7. Overall App Flow
- Tie everything together: 
  - Home Search -> Ranked Providers -> Provider Detail -> Book -> Confirmation -> Bookings Tab.
  - Bookings Tab -> Track button -> Tracking Screen.
  - Home App Bar -> Chat Icon -> Chat Screen -> Conversation.

## User Review Required

> [!WARNING]
> **Issue 1 (Firebase Query):** The requested query `FirebaseFirestore.instance.collection('bookings').orderBy('createdAt', descending: true)` will fetch **ALL** bookings from the database, not just the current user's. For a hackathon demo this is perfectly fine as it avoids the Firestore Missing Index error. Is this acceptable?

> [!IMPORTANT]
> **Issue 5 (Translation via API):** Calling the Gemini API to translate strings dynamically every time a widget rebuilds will cause the app to be very slow and hit API rate limits. I recommend we either:
> 1. Translate the strings once on app startup / language toggle and cache them.
> 2. Hardcode the translated strings (which were provided in the prompt) to guarantee instant performance during your hackathon demo. 
> I will proceed with Option 2 (Hardcoding the provided translations) while keeping the structure ready, or I can build a caching `TranslationService`. Please confirm if hardcoding the specific translations you provided is preferred for the demo's speed.

## Verification Plan
1. Launch app and verify the Bookings screen no longer errors out and shows the new empty state.
2. Verify the Chat icon navigates to the Chat Screen and shows the fake conversations.
3. Test the Gemini AI search on the home screen ("AC repair chahiye G-13 mein") and ensure the Agent Trace panel updates and ranked providers appear.
4. Verify the Tracking screen shows Google Maps with the two markers and a polyline.
5. Verify the language toggle successfully changes the app strings.
