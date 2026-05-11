# Sober Work & Service Exchange Module

A complete, production-ready Flutter module for SOBERSYNQ that enables community members to connect through work opportunities and volunteer service.

## 🌟 Features

### Core Functionality
- **Dual User Roles**: Looking for work/to volunteer OR Looking to hire/find volunteers
- **Comprehensive Job Posts**: Full-featured job/service postings with all required fields
- **Location-Based Filtering**: Geo-fencing with configurable search radius (default 25 miles)
- **Advanced Filtering**: Filter by job type, category, pay type, and distance
- **Smart Sorting**: Sort by newest, closest, soonest start date, or highest pay
- **Real-Time Updates**: Live feed updates using Firestore streams
- **Express Interest**: Users can show interest in opportunities
- **View Tracking**: Track how many people have viewed each post

### Job Post Types
- **Post Type**: Seeking work or Offering work
- **Job Types**: Day Labor, Short-Term Project, Part-Time, Full-Time, Could Become Full-Time
- **Categories**: Moving Help, House Cleaning, Gardening, Meal Prep, Sober Companioning, Volunteer Help, General
- **Pay Types**: Volunteer or Paid (Hourly/Flat Rate)

### Location Features
- Automatic geolocation using device GPS
- Manual address entry with validation
- Distance calculation using haversine formula
- Google Maps integration for directions
- Radius-based search (5-100 miles)

## 📁 Project Structure

```
sober_work_exchange/
├── models/
│   └── work_exchange_model.dart          # Data models and enums
├── services/
│   ├── job_post_service.dart             # Firestore CRUD operations
│   └── geo_filter_service.dart           # Location and distance calculations
├── providers/
│   └── work_exchange_provider.dart       # State management with ChangeNotifier
├── pages/
│   ├── job_feed_page.dart                # Main feed with filtering
│   ├── job_detail_page.dart              # Detailed job view
│   └── create_job_post_page.dart         # Create/edit job posts
├── widgets/
│   ├── job_card_widget.dart              # Job post card for feed
│   └── filter_bottom_sheet.dart          # Comprehensive filter UI
├── firestore.rules                        # Security rules
├── firestore.indexes.json                 # Required indexes
└── pubspec.yaml                           # Dependencies
```

## 🚀 Installation

### 1. Prerequisites
- Flutter SDK (3.0.0 or higher)
- Firebase project with Firestore enabled
- Android/iOS development environment

### 2. Add Dependencies

Copy the contents of `pubspec.yaml` to your project's pubspec.yaml:

```yaml
dependencies:
  cloud_firestore: ^4.13.0
  firebase_core: ^2.24.0
  provider: ^6.1.1
  geolocator: ^10.1.0
  geocoding: ^2.1.1
  intl: ^0.18.1
  url_launcher: ^6.2.2
```

Run:
```bash
flutter pub get
```

### 3. Copy Module Files

Copy the entire `sober_work_exchange` folder into your Flutter project's `lib/` directory:

```
your_project/
└── lib/
    ├── sober_work_exchange/
    │   ├── models/
    │   ├── services/
    │   ├── providers/
    │   ├── pages/
    │   └── widgets/
    └── main.dart
```

### 4. Configure Firebase

#### Firestore Security Rules
Deploy the security rules to Firebase:
```bash
firebase deploy --only firestore:rules
```

Or manually copy the contents of `firestore.rules` to your Firebase Console.

#### Firestore Indexes
Deploy the indexes:
```bash
firebase deploy --only firestore:indexes
```

Or manually create each index in the Firebase Console under Firestore > Indexes.

### 5. Platform-Specific Setup

#### Android (android/app/src/main/AndroidManifest.xml)
```xml
<manifest>
    <!-- Add permissions -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    <uses-permission android:name="android.permission.INTERNET" />
    
    <application>
        <!-- Your existing configuration -->
    </application>
</manifest>
```

#### iOS (ios/Runner/Info.plist)
```xml
<dict>
    <!-- Add location permissions -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>We need your location to show nearby work opportunities</string>
    <key>NSLocationAlwaysUsageDescription</key>
    <string>We need your location to show nearby work opportunities</string>
</dict>
```

### 6. Initialize in Your App

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'sober_work_exchange/providers/work_exchange_provider.dart';
import 'sober_work_exchange/pages/job_feed_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => WorkExchangeProvider()),
        // Your other providers...
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SOBERSYNQ',
      theme: ThemeData.dark(),
      home: const JobFeedPage(),
    );
  }
}
```

## 🎨 Design System

The module uses SOBERSYNQ's dark theme color palette:

- **Background**: `#1E1E2E`
- **Surface/Cards**: `#2D2D44`
- **Primary/Success**: `#4CAF50`
- **Text Primary**: `#FFFFFF`
- **Text Secondary**: `#FFFFFF70` (70% opacity)
- **Borders**: `#FFFFFF12` (12% opacity)

## 📱 Usage Examples

### Navigate to Job Feed
```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const JobFeedPage()),
);
```

### Create a New Post Programmatically
```dart
final provider = context.read<WorkExchangeProvider>();

final post = WorkExchangePost(
  id: '',
  userId: currentUserId,
  userName: currentUserName,
  postType: PostType.seekingWork,
  jobType: JobType.dayLabor,
  category: JobCategory.movingHelp,
  description: 'Need help moving furniture from apartment to storage',
  payType: PayType.paid,
  payAmount: 20.0,
  payRate: PayRate.hourly,
  location: GeoPoint(33.8303, -116.5453), // Palm Springs coordinates
  address: '123 Main St, Palm Springs, CA 92262',
  transportationAvailable: true,
  transportationRequired: false,
  startDate: DateTime.now().add(Duration(days: 1)),
  estimatedDuration: Duration(hours: 4),
  createdAt: DateTime.now(),
  updatedAt: DateTime.now(),
);

final postId = await provider.createPost(post);
```

### Filter Posts
```dart
final provider = context.read<WorkExchangeProvider>();

// Set filters
provider.setPostTypeFilter(PostType.offeringWork);
provider.setPayTypeFilter(PayType.paid);
provider.setRadiusMiles(50.0);
provider.setSortBy(SortBy.closest);

// Clear filters
provider.clearFilters();
```

### Express Interest
```dart
final provider = context.read<WorkExchangeProvider>();
await provider.expressInterest(postId, currentUserId);
```

## 🔧 Customization

### Adding Custom Categories
Edit `models/work_exchange_model.dart`:

```dart
enum JobCategory {
  movingHelp,
  houseCleaning,
  gardening,
  mealPrep,
  soberCompanioning,
  volunteerHelp,
  general,
  yourNewCategory, // Add here

  String get displayName {
    switch (this) {
      // ... existing cases
      case JobCategory.yourNewCategory:
        return 'Your New Category';
    }
  }
}
```

### Changing Default Search Radius
Edit `providers/work_exchange_provider.dart`:

```dart
double _radiusMiles = 50.0; // Change from 25.0 to your preferred default
```

### Customizing Theme Colors
All colors are defined inline in the widgets. Search for color hex codes like `0xFF4CAF50` and replace with your brand colors.

## 🧪 Testing

### Unit Tests
```dart
test('Calculate distance between two points', () {
  final geoService = GeoFilterService();
  final distance = geoService.calculateDistance(
    lat1: 34.0522, lon1: -118.2437, // Los Angeles
    lat2: 33.8303, lon2: -116.5453, // Palm Springs
  );
  expect(distance, greaterThan(0));
  expect(distance, lessThan(150));
});
```

### Integration Tests
Test the complete flow from creating a post to viewing it:

```dart
testWidgets('Create and view job post', (WidgetTester tester) async {
  await tester.pumpWidget(MyApp());
  
  // Tap FAB to create post
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  
  // Fill out form
  await tester.enterText(find.byType(TextFormField).first, 'Test job');
  // ... more form interactions
  
  // Submit
  await tester.tap(find.text('Create Post'));
  await tester.pumpAndSettle();
  
  // Verify post appears in feed
  expect(find.text('Test job'), findsOneWidget);
});
```

## 🔒 Security Considerations

1. **User Authentication**: The module includes TODO comments where you need to integrate your auth system
2. **Post Ownership**: Security rules enforce that users can only edit/delete their own posts
3. **Input Validation**: All user inputs are validated both client-side and in Firestore rules
4. **Location Privacy**: Only approximate location (address) is shown, not exact coordinates

### Important TODOs
Search for `// TODO:` comments in the code to integrate with your existing:
- Authentication system (user IDs, names, photos)
- Analytics tracking
- Push notifications
- Deep linking
- Share functionality

## 📊 Firestore Data Structure

```
work_service_exchange (collection)
  └── {postId} (document)
      ├── userId: string
      ├── userName: string
      ├── userPhotoUrl: string | null
      ├── postType: string ('seekingWork' | 'offeringWork')
      ├── jobType: string
      ├── category: string
      ├── description: string
      ├── payType: string ('volunteer' | 'paid')
      ├── payAmount: number | null
      ├── payRate: string | null ('hourly' | 'flat')
      ├── location: GeoPoint
      ├── address: string
      ├── transportationAvailable: boolean
      ├── transportationRequired: boolean
      ├── startDate: timestamp
      ├── estimatedDurationMinutes: number | null
      ├── createdAt: timestamp
      ├── updatedAt: timestamp
      ├── isActive: boolean
      ├── viewCount: number
      └── interestedUserIds: array<string>
```

## 🐛 Troubleshooting

### Location permissions not working
- Check platform-specific permission strings in AndroidManifest.xml and Info.plist
- Test on real device (not simulator/emulator)
- Ensure location services are enabled on the device

### Firestore queries failing
- Verify all indexes are deployed (check Firebase Console > Firestore > Indexes)
- Check security rules are properly configured
- Ensure user is authenticated

### Build errors
- Run `flutter clean && flutter pub get`
- Ensure all dependencies are compatible versions
- Check that Firebase is properly initialized

## 📈 Performance Optimization

1. **Pagination**: The module loads 50-100 posts at a time. Adjust in `JobPostService`:
```dart
Future<List<WorkExchangePost>> getAllActivePosts({int limit = 100}) async {
```

2. **Caching**: Consider implementing local caching with Hive or SharedPreferences

3. **Image Optimization**: User photos are URLs. Consider using `cached_network_image` package

4. **Geo-Filtering**: For very large datasets, consider GeoFlutterFire for better geohash-based queries

## 🚢 Deployment Checklist

- [ ] Update user authentication integration
- [ ] Configure Firebase project
- [ ] Deploy Firestore rules
- [ ] Deploy Firestore indexes
- [ ] Test location permissions on both platforms
- [ ] Add analytics tracking
- [ ] Implement push notifications for interested users
- [ ] Add deep linking for shared posts
- [ ] Configure Google Maps API key for production
- [ ] Test on various screen sizes
- [ ] Review and update privacy policy

## 📝 License

This module is part of SOBERSYNQ and follows the project's licensing terms.

## 🤝 Support

For issues, feature requests, or questions about integration:
- Review inline code comments
- Check TODO markers for integration points
- Consult Firebase documentation for Firestore queries

## 🎯 Future Enhancements

- Push notifications when someone expresses interest
- In-app messaging between poster and interested users
- Rating/review system after job completion
- Recurring job posts
- Job templates for common services
- Admin moderation tools
- Reporting inappropriate posts
- Email notifications
- SMS reminders
- Calendar integration
