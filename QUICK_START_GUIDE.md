# ReadyBro Platform - Quick Start Guide

## 🚀 Getting Started with New Features

This guide will help you quickly integrate the newly implemented features into your apps.

---

## 📱 Feature Integration Checklist

### Phase 1: Core Setup (1 hour)
- [ ] Review all new service files created
- [ ] Update pubspec.yaml with any new dependencies
- [ ] Configure Firebase Console for Phone Auth
- [ ] Enable reCAPTCHA in Firebase Console
- [ ] Create required Firestore collections

### Phase 2: Authentication (2 hours)
- [ ] Integrate OTP into login flow
- [ ] Add OTP verification screen
- [ ] Test with real phone numbers
- [ ] Set up phone auth for both rbnet and engineerbro

### Phase 3: Notifications (2 hours)
- [ ] Add notification UI to home page
- [ ] Integrate notification streams
- [ ] Test FCM push notifications
- [ ] Add notification preferences screen

### Phase 4: Feature Access (1 hour)
- [ ] Add login prompts to booking flows
- [ ] Implement guest mode UI
- [ ] Test access control logic
- [ ] Add analytics logging

### Phase 5: Location Services (1 hour)
- [ ] Populate service_locations collection
- [ ] Test location-based filtering
- [ ] Verify distance calculations
- [ ] Create Firestore indexes

### Phase 6: Advanced Features (2 hours)
- [ ] Set up Cloud Functions for OTP backend verification
- [ ] Configure job completion OTP flow
- [ ] Test end-to-end booking + OTP flow
- [ ] Deploy to staging

**Total Estimated Time**: 9 hours

---

## 🔧 Code Snippets for Quick Integration

### 1. Add OTP to Login Screen

**File**: `rbnet/lib/modern_login_page.dart`

```dart
import '../screens/otp_verification_screen.dart';
import '../services/otp_auth_service.dart';

// In your login button handler:
Future<void> _handlePhoneLogin(String phoneNumber) async {
  try {
    final otpService = OTPAuthService();
    final sent = await otpService.sendOTP(phoneNumber);
    
    if (sent && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OTPVerificationScreen(
            phoneNumber: phoneNumber,
            onSuccess: () {
              // Navigate to home
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const CleanMainPage()),
                (route) => false,
              );
            },
            onCancel: () => Navigator.pop(context),
            onError: (error) => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            ),
          ),
        ),
      );
    }
  } catch (e) {
    print('Error: $e');
  }
}
```

### 2. Add Login Prompt to Service Details

**File**: `rbnet/lib/pages/clean_service_detail_page.dart`

```dart
import '../widgets/login_prompt_dialog.dart';
import '../services/guest_access_service.dart';

// In your booking button:
void _handleBookNow() {
  final guestService = GuestAccessService();
  
  if (!guestService.canAccessBooking()) {
    showLoginPrompt(
      context,
      title: 'Sign In to Book',
      message: 'Create an account to request this service',
      context_name: 'service_detail_booking',
      onLogin: () {
        Navigator.of(context).pushNamed('/login');
      },
      onSignup: () {
        Navigator.of(context).pushNamed('/signup');
      },
      onDismiss: () {
        print('User dismissed login prompt');
      },
    );
    return;
  }
  
  // Continue with booking...
}
```

### 3. Add Notification Badge to Home

**File**: `rbnet/lib/pages/clean_home_page.dart`

```dart
import '../services/enhanced_notification_service.dart';

// In your header widget:
StreamBuilder<int>(
  stream: EnhancedNotificationService().getUnreadCountStream(),
  builder: (context, snapshot) {
    final unreadCount = snapshot.data ?? 0;
    
    return Stack(
      children: [
        GFIconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationsPage(),
              ),
            );
          },
        ),
        if (unreadCount > 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              child: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  },
)
```

### 4. Get Nearby Services

**File**: `rbnet/lib/pages/clean_home_page.dart`

```dart
import '../services/location_based_services_filter.dart';

// In your loadData method:
Future<void> _loadNearbyServices() async {
  final filterService = LocationBasedServicesFilter();
  final location = _locationService.currentLocation;
  
  if (location == null) return;
  
  try {
    final nearbyServices = await filterService.getServicesNearby(
      latitude: location.latitude,
      longitude: location.longitude,
      radiusInKm: 10.0, // 10km radius
      cityName: _locationService.currentCity,
    );
    
    setState(() {
      _nearbyServices = nearbyServices;
    });
  } catch (e) {
    print('Error loading nearby services: $e');
  }
}
```

### 5. Send Notification for Job Completion

**File**: `engineerbro/lib/screens/job_completion_screen.dart`

```dart
import '../services/job_completion_otp_service.dart';
import '../services/enhanced_notification_service.dart';

// When engineer marks job as complete:
Future<void> _completeJob(String bookingId) async {
  try {
    final otpService = JobCompletionOTPService();
    
    // Generate OTP
    final otp = await otpService.generateJobCompletionOTP(bookingId);
    
    // Get customer info from Firestore
    final bookingDoc = await FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .get();
    
    final customerId = bookingDoc.data()?['userId'];
    final customerName = bookingDoc.data()?['customerName'];
    
    // Send notification with OTP
    final notificationService = EnhancedNotificationService();
    await notificationService.notifyJobCompletion(
      bookingId,
      customerId,
      'You', // Engineer name
      otp,
    );
    
    // Show confirmation to engineer
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('OTP sent to customer: $otp')),
    );
  } catch (e) {
    print('Error: $e');
  }
}
```

### 6. Verify Job Completion OTP

**File**: `rbnet/lib/screens/otp_verification_screen.dart` (new screen)

```dart
import '../services/job_completion_otp_service.dart';

// In new OTP screen for job verification:
Future<void> _verifyJobCompletionOTP(
  String bookingId,
  String enteredOTP,
) async {
  try {
    final otpService = JobCompletionOTPService();
    final verified = await otpService.verifyJobCompletionOTP(
      bookingId,
      enteredOTP,
    );
    
    if (verified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job verified! Thank you.')),
      );
      Navigator.pop(context);
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Verification failed: $e')),
    );
  }
}
```

### 7. Add Notifications Page

**Create file**: `rbnet/lib/screens/notifications_page.dart`

```dart
import 'package:flutter/material.dart';
import '../design_system/clean_design_system.dart';
import '../services/enhanced_notification_service.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _notificationService = EnhancedNotificationService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: StreamBuilder(
        stream: _notificationService.getNotificationsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final notifications = snapshot.data!.docs;

          if (notifications.isEmpty) {
            return const Center(
              child: Text('No notifications'),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index].data();
              return ListTile(
                title: Text(notification['title']),
                subtitle: Text(notification['message']),
                trailing: notification['isRead']
                    ? null
                    : const Icon(Icons.circle, color: Colors.blue, size: 10),
                onTap: () {
                  _notificationService.markAsRead(notifications[index].id);
                },
              );
            },
          );
        },
      ),
    );
  }
}
```

---

## 🔐 Firebase Console Setup

### Step 1: Enable Phone Authentication
```
Firebase Console → Authentication → Sign-in method
→ Phone → Enable → Configure test numbers (optional)
```

### Step 2: Enable reCAPTCHA
```
Firebase Console → Authentication → reCAPTCHA Enterprise
→ Create key → Add site key to code
```

### Step 3: Create Firestore Indexes
```
Firestore → Indexes → Create index
- Collection: service_locations
- Fields: city (Asc), isActive (Asc)

- Collection: bookings
- Fields: userId (Asc), status (Asc), createdAt (Desc)
```

### Step 4: Update Security Rules
```
Firestore → Rules → Copy from TECHNICAL_REFERENCE.md
```

---

## 🧪 Testing Scenarios

### Test 1: Guest Browsing
```
1. Don't login
2. Can see services, search, read reviews
3. Try to click "Book Now" → Login prompt appears
4. Can dismiss and continue browsing
```

### Test 2: OTP Login
```
1. Click login
2. Enter phone number
3. Receive OTP via SMS
4. Enter OTP in app
5. Successfully logged in
```

### Test 3: Job Completion
```
1. Engineer accepts job
2. Engineer marks complete
3. Customer receives notification with OTP
4. Customer enters OTP
5. Booking status updates to "completed"
6. Customer can write review
```

### Test 4: Location Filtering
```
1. Open home page (location enabled)
2. See services sorted by distance
3. Scroll to bottom of list
4. Services are within configured radius
5. Change location → Results update
```

---

## 📚 File Reference

### New Service Files
```
rbnet/
├── lib/
│   ├── services/
│   │   ├── otp_auth_service.dart ⭐
│   │   ├── recaptcha_service.dart ⭐
│   │   ├── enhanced_notification_service.dart ⭐
│   │   ├── guest_access_service.dart ⭐
│   │   └── location_based_services_filter.dart ⭐
│   ├── screens/
│   │   └── otp_verification_screen.dart ⭐
│   └── widgets/
│       ├── app_header.dart ⭐
│       └── login_prompt_dialog.dart ⭐

engineerbro/
├── lib/
│   └── services/
│       ├── otp_auth_service.dart ⭐
│       ├── job_completion_otp_service.dart ⭐
│       └── enhanced_notification_service.dart ⭐

adminbro/
├── lib/
│   └── services/
│       └── enhanced_notification_service.dart ⭐
```

⭐ = Newly created

---

## 🚨 Common Pitfalls

1. **Forgetting to enable Firebase services**
   - Phone Auth, FCM, reCAPTCHA must be enabled in Firebase Console

2. **Not saving FCM tokens**
   - Must save token to user document for notifications to work

3. **Firestore rules blocking operations**
   - Update security rules before deploying

4. **Missing Firestore indexes**
   - Location-based queries need composite indexes

5. **OTP expires too quickly**
   - Default 10 minutes, adjust in job_completion_otp_service.dart if needed

---

## 📞 Support

- Review `TECHNICAL_REFERENCE.md` for architecture details
- Check `FEATURE_IMPLEMENTATION_GUIDE.md` for integration steps
- Look at database schema in `TECHNICAL_REFERENCE.md` for data structure

---

**Document Version**: 1.0  
**Last Updated**: February 4, 2026  
**Status**: Ready for Implementation
