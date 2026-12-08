import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

class AppConstants {
  static const String appName = 'PG Finder';
  static const String usersCollection = 'users';
  static const String ownersCollection = 'owners';
  static const String pgsCollection = 'pgs';
  static const String favouritesCollection = 'favourites';
  static const String fcmTopicAllUsers = 'all_users';

  static const List<String> genderOptions = ['Male', 'Female', 'Other'];
  static const List<String> pgGenderCategories = ['Boys', 'Girls', 'Co-ed'];
  static const List<String> sharingTypes = [
    'Single',
    'Double',
    'Triple',
    'Four Sharing',
    'Dormitory',
  ];
  static const List<String> foodOptions = ['Veg', 'Non-Veg', 'Both', 'None'];
  static const List<String> amenitiesList = [
    'WiFi',
    'Laundry',
    'Power Backup',
    'CCTV',
    'Parking',
    'Gym',
    'Housekeeping',
    'RO Water',
    'TV',
    'Refrigerator',
    'Washing Machine',
    'Security Guard',
    'Lift',
    'Attached Bathroom',
    'Balcony',
  ];

  static const String demoUserEmail = 'user@pgfinder.demo';
  static const String demoOwnerEmail = 'owner@pgfinder.demo';
  static const String demoPassword = 'Demo@123';
}

class AppAssets {
  static const String appIcon = 'assets/images/branding/pg_finder_app_icon.png';
  static const String banner = 'assets/images/branding/pg_finder_banner.png';

  static const String studentIllustration =
      'assets/images/illustrations/student_user.png';
  static const String ownerIllustration =
      'assets/images/illustrations/pg_owner.png';

  static const String pgExterior1 =
      'assets/images/pg_photos/pg_building_exterior_1.png';
  static const String pgExterior2 =
      'assets/images/pg_photos/pg_hostel_exterior_2.png';
  static const String pgExterior3 =
      'assets/images/pg_photos/pg_building_exterior_3.png';
  static const String privateRoom =
      'assets/images/pg_photos/private_bedroom.png';
  static const String sharedRoom = 'assets/images/pg_photos/shared_room.png';
  static const String cityLocation =
      'assets/images/pg_photos/city_location.png';

  static const List<String> defaultPgGallery = [
    pgExterior1,
    privateRoom,
    sharedRoom,
  ];
}

class AppEnv {
  /// True only when real Firebase credentials are configured and initialized.
  static bool get isFirebaseReady {
    if (Firebase.apps.isEmpty) return false;
    try {
      final opts = DefaultFirebaseOptions.currentPlatform;
      return !opts.apiKey.startsWith('YOUR_');
    } catch (_) {
      return false;
    }
  }
}
