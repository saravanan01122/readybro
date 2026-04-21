# ReadyBro Platform - Technical Reference

## 🏗️ Architecture Overview

### Three-App Architecture
```
ReadyBro Platform
├── rbnet (Customer App)
│   ├── Browse services
│   ├── Make bookings
│   ├── Track jobs
│   └── Manage profile
├── engineerbro (Service Provider App)
│   ├── Receive bookings
│   ├── Accept jobs
│   ├── Complete jobs
│   └── Track earnings
└── adminbro (Admin Panel)
    ├── Manage engineers
    ├── Manage services
    ├── Manage locations
    └── Monitor bookings
```

---

## 📦 New Services Created

### ReadyBro (rbnet)
1. **OTPAuthService** - Phone authentication via Firebase
2. **RecaptchaService** - Bot detection and security
3. **EnhancedNotificationService** - Real-time notifications
4. **GuestAccessService** - Access control for features
5. **LocationBasedServicesFilter** - Location-aware service filtering

### EngineerBro
1. **OTPAuthService** - Phone authentication
2. **JobCompletionOTPService** - OTP for job verification
3. **EnhancedNotificationService** - Engineer notifications

### AdminBro
1. **EnhancedNotificationService** - Admin notifications

---

## 🔄 Data Flow Diagrams

### OTP Authentication Flow
```
User enters phone
    ↓
OTPAuthService.sendOTP()
    ↓
Firebase Phone Auth
    ↓
SMS sent to user
    ↓
OTPVerificationScreen (UI)
    ↓
User enters code
    ↓
OTPAuthService.verifyOTP()
    ↓
PhoneAuthCredential
    ↓
Firebase.signInWithCredential()
    ↓
User authenticated
```

### Job Completion Flow
```
Engineer marks job done
    ↓
JobCompletionOTPService.generateJobCompletionOTP()
    ↓
OTP saved to Firestore
    ↓
EnhancedNotificationService.notifyJobCompletion()
    ↓
FCM notification sent to customer
    ↓
Customer receives notification
    ↓
Customer opens app and enters OTP
    ↓
JobCompletionOTPService.verifyJobCompletionOTP()
    ↓
Booking marked as completed
    ↓
Customer can write review
```

### Guest Access Flow
```
User opens app (not logged in)
    ↓
Can view: Services, Categories, Reviews
    ↓
Tries to book
    ↓
GuestAccessService.canAccessBooking() = false
    ↓
showLoginPrompt()
    ↓
User logs in/signs up
    ↓
Now has access to: Booking, Address management, Payment
```

### Location-Based Service Discovery
```
User enables location
    ↓
App gets latitude/longitude
    ↓
LocationBasedServicesFilter.getServicesNearby()
    ↓
Query Firestore by city
    ↓
Calculate distance (Haversine)
    ↓
Filter by radius (e.g., 5km)
    ↓
Sort by distance
    ↓
Return available services
```

---

## 🗄️ Firestore Schema

### Users Collection
```
users/{userId}
├── name: string
├── email: string
├── phoneNumber: string
├── profilePicture: string
├── role: string (customer|engineer|admin)
├── fcmToken: string
├── createdAt: timestamp
├── notifications/
│   └── {notificationId}
│       ├── title: string
│       ├── message: string
│       ├── type: string
│       ├── priority: string
│       ├── isRead: boolean
│       ├── createdAt: timestamp
│       └── bookingId: string (optional)
├── addresses/
│   └── {addressId}
│       ├── label: string
│       ├── street: string
│       ├── city: string
│       ├── state: string
│       ├── zip: string
│       ├── latitude: number
│       ├── longitude: number
│       └── isDefault: boolean
└── security/
    └── recaptcha
        ├── lastScore: number
        └── lastCheckTime: timestamp
```

### Bookings Collection
```
bookings/{bookingId}
├── userId: string
├── engineerId: string (optional)
├── serviceId: string
├── status: string (pending|accepted|in_progress|completed)
├── locationId: string
├── addressId: string
├── scheduledTime: timestamp
├── completedTime: timestamp (optional)
├── completionVerifiedByOTP: boolean
├── amount: number
├── paymentStatus: string
├── createdAt: timestamp
└── updatedAt: timestamp
```

### Job Completion OTPs
```
job_completion_otps/{bookingId}
├── otp: string
├── bookingId: string
├── engineerId: string
├── createdAt: timestamp
├── expiresAt: timestamp
├── isVerified: boolean
├── verificationAttempts: number
├── maxAttempts: number
└── verifiedAt: timestamp (optional)
```

### Service Locations
```
service_locations/{locationId}
├── serviceId: string
├── serviceName: string
├── city: string
├── state: string
├── zip: string
├── latitude: number
├── longitude: number
├── serviceCategories: array<string>
├── isActive: boolean
├── basePricing: number
├── estimatedDuration: number (minutes)
└── availableEngineers: number
```

### OTP Sessions
```
otp_sessions/{userId}
├── phoneNumber: string
├── verificationId: string
├── createdAt: timestamp
└── expiresAt: timestamp
```

### reCAPTCHA Logs
```
recaptcha_logs/{logId}
├── userId: string
├── action: string (login|signup|payment|booking)
├── status: string (success|failed|suspicious)
├── score: number (0.0-1.0)
├── timestamp: timestamp
└── userAgent: string
```

---

## 🔑 API Endpoints (Cloud Functions Required)

### OTP Verification (Backend)
```
POST /verifyOTP
{
  "userId": "string",
  "otp": "string",
  "verificationId": "string"
}
Response: { verified: boolean, message: string }
```

### reCAPTCHA Verification (Backend)
```
POST /verifyRecaptcha
{
  "token": "string",
  "action": "string",
  "expectedAction": "string"
}
Response: { valid: boolean, score: number }
```

### Geocoding (External API)
```
GET /geocode
?city=string&state=string
Response: { latitude: number, longitude: number }
```

---

## 🛡️ Security Rules (Firestore)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write own profile
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
      
      // Users can read own notifications
      match /notifications/{notificationId} {
        allow read: if request.auth.uid == userId;
        allow write: if false; // Only backend can write
      }
      
      // Users can read/write own addresses
      match /addresses/{addressId} {
        allow read, write: if request.auth.uid == userId;
      }
    }
    
    // Bookings are visible to customer and assigned engineer
    match /bookings/{bookingId} {
      allow read: if request.auth.uid == resource.data.userId
                     || request.auth.uid == resource.data.engineerId;
      allow create: if request.auth.uid != null;
      allow update: if request.auth.uid == resource.data.userId
                       || request.auth.uid == resource.data.engineerId;
    }
    
    // OTP verification done server-side only
    match /job_completion_otps/{bookingId} {
      allow read: if false;
      allow write: if false; // Only Cloud Functions
    }
    
    // Services are public read
    match /services/{serviceId} {
      allow read: if true;
      allow write: if request.auth.token.admin == true;
    }
    
    // Service locations public read
    match /service_locations/{locationId} {
      allow read: if true;
      allow write: if request.auth.token.admin == true;
    }
  }
}
```

---

## 📱 Key Dependencies

### Flutter
- `firebase_auth: ^4.0.0` - Authentication
- `cloud_firestore: ^4.0.0` - Database
- `firebase_messaging: ^14.0.0` - Push notifications
- `provider: ^6.0.0` - State management
- `getwidget: ^4.0.0` - UI components
- `geoflutterfire2: ^0.1.0` - Geolocation (optional)

### Platform-Specific
- iOS: Sign In with Apple
- Android: Google Sign-In, Phone authentication

---

## 🔍 How to Test

### Test OTP Flow
```bash
1. Open app
2. Go to login
3. Enter valid phone number
4. Receive OTP via SMS
5. Enter OTP in dialog
6. Should authenticate successfully
```

### Test Notifications
```bash
1. Create booking in rbnet
2. Accept booking in engineerbro
3. Check notifications appear in both apps
4. Mark booking complete
5. OTP sent and appears in notification
```

### Test Guest Mode
```bash
1. Don't login
2. Can browse services ✓
3. Try to book → Login prompt appears ✓
4. Cancel prompt
5. Can continue browsing ✓
```

### Test Location Filtering
```bash
1. Enable location
2. Open home page
3. Services shown based on location
4. Change radius filter
5. Services update correctly
```

---

## 🐛 Common Issues & Solutions

### Issue: OTP not sending
**Solution**:
- Check Firebase Phone Auth is enabled
- Verify test phone numbers in Firebase Console
- Check SMS quota (usually 100 free messages/month)

### Issue: Notifications not appearing
**Solution**:
- Verify FCM token is saved to Firestore
- Check Firestore rules allow notification read
- Ensure app has notification permission

### Issue: Location services not working
**Solution**:
- Check location permission is granted
- Verify coordinates are valid (-90 to 90, -180 to 180)
- Check Firestore indexes for location queries

### Issue: reCAPTCHA not initializing
**Solution**:
- Add reCAPTCHA site key to Firebase Console
- Load reCAPTCHA script before using
- Check browser allows script loading

---

## 📊 Monitoring & Analytics

### Key Metrics to Track
- OTP success rate
- Login conversion rate (from prompts)
- Average time to job completion
- Notification delivery rate
- reCAPTCHA score distribution
- Location filter accuracy

### Firestore Collection Sizes
- Access logs: ~1-5MB per 100k users
- Notifications: ~50KB per user (30-day retention)
- Job OTPs: <1MB (10-min expiration)

---

## 🚀 Performance Optimization

1. **Pagination**: Limit notifications to last 100
2. **Caching**: Cache service locations locally
3. **Batch Operations**: Use batch writes for bulk notifications
4. **Indexing**: Create composite indexes for common queries
5. **Rate Limiting**: Throttle OTP requests to prevent abuse

---

## 📝 Environment Variables

Create `.env` files for each app:

```env
# rbnet/.env
FIREBASE_API_KEY=AIzaSyCXZHFDZAAW8Q5MnALq0t__553lGYeq9b4
RECAPTCHA_SITE_KEY=6LeIxAcTAAAAAJcZVRqyHh71UMIEGNQ_MXjiZKhI
GOOGLE_MAPS_API_KEY=AIzaSyD...

# engineerbro/.env
FIREBASE_API_KEY=AIzaSyCXZHFDZAAW8Q5MnALq0t__553lGYeq9b4

# adminbro/.env
FIREBASE_API_KEY=AIzaSyCXZHFDZAAW8Q5MnALq0t__553lGYeq9b4
```

---

**Last Updated**: February 4, 2026  
**Version**: 1.0  
**Status**: Ready for Integration
