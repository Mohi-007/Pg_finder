import '../models/pg_model.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

class SeedData {
  static const String demoUserUid = 'demo_user_001';
  static const String demoOwnerUid = 'demo_owner_001';

  static UserModel demoUser() {
    final now = DateTime.now();
    return UserModel(
      uid: demoUserUid,
      name: 'Aarav Sharma',
      email: AppConstants.demoUserEmail,
      phone: '9876543210',
      address: 'Koramangala 4th Block, Bengaluru',
      dob: DateTime(2002, 5, 14),
      gender: 'Male',
      role: UserRole.user,
      occupation: OccupationType.student,
      college: 'Christ University',
      course: 'B.Tech Computer Science',
      year: '3rd Year',
      rentBudgetMin: 7000,
      rentBudgetMax: 13000,
      preferredGender: 'Male',
      preferredAc: true,
      preferredFood: 'Both',
      preferredSharing: const ['Single', 'Double'],
      createdAt: now,
      updatedAt: now,
    );
  }

  static UserModel demoOwner() {
    final now = DateTime.now();
    return UserModel(
      uid: demoOwnerUid,
      name: 'Rajesh Verma',
      email: AppConstants.demoOwnerEmail,
      phone: '9845012345',
      address: 'Koramangala 5th Block, Bengaluru',
      gender: 'Male',
      role: UserRole.owner,
      createdAt: now,
      updatedAt: now,
    );
  }

  static List<PgModel> samplePgs() {
    final now = DateTime.now();
    return [
      PgModel(
        id: 'pg_001',
        ownerUid: demoOwnerUid,
        name: 'BlueSky Executive Boys PG',
        phone: '9845012345',
        email: AppConstants.demoOwnerEmail,
        address: '80 Feet Road, Koramangala 4th Block, Bengaluru',
        latitude: 12.9352,
        longitude: 77.6245,
        rentMin: 8500,
        rentMax: 14500,
        genderCategory: 'Boys',
        sharingTypes: const ['Single', 'Double', 'Triple'],
        hasAc: true,
        hasNonAc: true,
        foodPreference: 'Both',
        amenities: const [
          'WiFi',
          'Laundry',
          'Power Backup',
          'CCTV',
          'RO Water',
          'Housekeeping',
          'Attached Bathroom',
        ],
        imageUrls: const [
          AppAssets.pgExterior1,
          AppAssets.privateRoom,
          AppAssets.sharedRoom,
        ],
        favouriteCount: 14,
        description:
            'Modern student and working professional PG within walking distance of Koramangala cafés, bus stops, and tech parks. Includes high-speed WiFi and 3-times home-style meals.',
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      PgModel(
        id: 'pg_002',
        ownerUid: demoOwnerUid,
        name: 'Serene Crest Girls Residency',
        phone: '9845098765',
        email: 'serene.pg@pgfinder.demo',
        address: '100 Feet Road, Indiranagar, Bengaluru',
        latitude: 12.9784,
        longitude: 77.6408,
        rentMin: 9500,
        rentMax: 16000,
        genderCategory: 'Girls',
        sharingTypes: const ['Single', 'Double'],
        hasAc: true,
        hasNonAc: false,
        foodPreference: 'Veg',
        amenities: const [
          'WiFi',
          'Security Guard',
          'CCTV',
          'Washing Machine',
          'Lift',
          'RO Water',
          'Balcony',
        ],
        imageUrls: const [
          AppAssets.pgExterior3,
          AppAssets.privateRoom,
          AppAssets.cityLocation,
        ],
        favouriteCount: 22,
        description:
            'Safe and peaceful women-only PG near Indiranagar Metro Station with biometric entry, 24x7 security guard, and fresh pure-veg meals.',
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now,
      ),
      PgModel(
        id: 'pg_003',
        ownerUid: 'demo_owner_002',
        name: 'Metro Nest Co-ed Living',
        phone: '9900112233',
        email: 'metronest@pgfinder.demo',
        address: '27th Main Road, HSR Layout Sector 1, Bengaluru',
        latitude: 12.9121,
        longitude: 77.6446,
        rentMin: 7500,
        rentMax: 12500,
        genderCategory: 'Co-ed',
        sharingTypes: const ['Double', 'Triple', 'Four Sharing'],
        hasAc: true,
        hasNonAc: true,
        foodPreference: 'Both',
        amenities: const [
          'WiFi',
          'Gym',
          'Power Backup',
          'Parking',
          'Housekeeping',
          'Refrigerator',
        ],
        imageUrls: const [
          AppAssets.pgExterior2,
          AppAssets.sharedRoom,
          AppAssets.privateRoom,
        ],
        favouriteCount: 9,
        description:
            'Vibrant co-living PG in HSR Layout featuring a mini gym, common lounge, dedicated parking, and flexible sharing options.',
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now,
      ),
      PgModel(
        id: 'pg_004',
        ownerUid: 'demo_owner_003',
        name: 'TechPark Comfort Stay',
        phone: '9741055566',
        email: 'techpark@pgfinder.demo',
        address: 'ITPL Main Road, Whitefield, Bengaluru',
        latitude: 12.9698,
        longitude: 77.7500,
        rentMin: 6500,
        rentMax: 11000,
        genderCategory: 'Boys',
        sharingTypes: const ['Double', 'Triple', 'Dormitory'],
        hasAc: false,
        hasNonAc: true,
        foodPreference: 'Veg',
        amenities: const [
          'WiFi',
          'Laundry',
          'RO Water',
          'Parking',
          'TV',
        ],
        imageUrls: const [
          AppAssets.sharedRoom,
          AppAssets.pgExterior2,
          AppAssets.cityLocation,
        ],
        favouriteCount: 6,
        description:
            'Budget-friendly accommodation close to Whitefield IT corridor with daily housekeeping and spacious rooms.',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now,
      ),
      PgModel(
        id: 'pg_005',
        ownerUid: 'demo_owner_004',
        name: 'Horizon Square Co-ed Suites',
        phone: '9611223344',
        email: 'horizon@pgfinder.demo',
        address: 'Phase 1, Electronic City, Bengaluru',
        latitude: 12.8452,
        longitude: 77.6602,
        rentMin: 8000,
        rentMax: 13500,
        genderCategory: 'Co-ed',
        sharingTypes: const ['Single', 'Double'],
        hasAc: true,
        hasNonAc: true,
        foodPreference: 'None',
        amenities: const [
          'WiFi',
          'CCTV',
          'Power Backup',
          'Lift',
          'Attached Bathroom',
          'Refrigerator',
        ],
        imageUrls: const [
          AppAssets.pgExterior3,
          AppAssets.pgExterior1,
          AppAssets.privateRoom,
        ],
        favouriteCount: 11,
        description:
            'Independent studio-style PG rooms in Electronic City Phase 1 with pantry fridge, attached balconies, and zero curfew.',
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }
}
