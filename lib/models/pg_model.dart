import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class PgModel {
  final String id;
  final String ownerUid;
  final String name;
  final String phone;
  final String email;
  final String address;
  final double latitude;
  final double longitude;
  final double rentMin;
  final double rentMax;
  final String genderCategory; // Boys, Girls, Co-ed
  final List<String> sharingTypes; // Single, Double, Triple, etc.
  final bool hasAc;
  final bool hasNonAc;
  final String foodPreference; // Veg, Non-Veg, Both, None
  final List<String> amenities;
  final List<String> imageUrls;
  final bool isVisible;
  final int favouriteCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? description;

  // Computed (not stored)
  double? distanceKm;
  double? matchScore;

  PgModel({
    required this.id,
    required this.ownerUid,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.rentMin,
    required this.rentMax,
    required this.genderCategory,
    required this.sharingTypes,
    required this.hasAc,
    required this.hasNonAc,
    required this.foodPreference,
    required this.amenities,
    required this.imageUrls,
    this.isVisible = true,
    this.favouriteCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.distanceKm,
    this.matchScore,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  static DateTime _parseDate(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
    return DateTime.now();
  }

  factory PgModel.fromMap(Map<String, dynamic> map, String id) {
    final geo = map['location'];
    double lat = 0, lng = 0;
    if (geo is GeoPoint) {
      lat = geo.latitude;
      lng = geo.longitude;
    } else if (map['latitude'] != null) {
      lat = (map['latitude'] as num).toDouble();
      lng = (map['longitude'] as num?)?.toDouble() ?? 0;
    }

    return PgModel(
      id: id,
      ownerUid: map['ownerUid'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      address: map['address'] ?? '',
      latitude: lat,
      longitude: lng,
      rentMin: (map['rentMin'] as num?)?.toDouble() ?? 0,
      rentMax: (map['rentMax'] as num?)?.toDouble() ?? 0,
      genderCategory: map['genderCategory'] ?? 'Co-ed',
      sharingTypes: map['sharingTypes'] != null
          ? List<String>.from(map['sharingTypes'])
          : [],
      hasAc: map['hasAc'] ?? false,
      hasNonAc: map['hasNonAc'] ?? true,
      foodPreference: map['foodPreference'] ?? 'Both',
      amenities: map['amenities'] != null
          ? List<String>.from(map['amenities'])
          : [],
      imageUrls: map['imageUrls'] != null
          ? List<String>.from(map['imageUrls'])
          : [],
      isVisible: map['isVisible'] ?? true,
      favouriteCount: (map['favouriteCount'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      description: map['description'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerUid': ownerUid,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'location': GeoPoint(latitude, longitude),
      'latitude': latitude,
      'longitude': longitude,
      'rentMin': rentMin,
      'rentMax': rentMax,
      'genderCategory': genderCategory,
      'sharingTypes': sharingTypes,
      'hasAc': hasAc,
      'hasNonAc': hasNonAc,
      'foodPreference': foodPreference,
      'amenities': amenities,
      'imageUrls': imageUrls,
      'isVisible': isVisible,
      'favouriteCount': favouriteCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'description': description,
    };
  }

  Map<String, dynamic> toJsonMap() {
    return {
      'id': id,
      'ownerUid': ownerUid,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'rentMin': rentMin,
      'rentMax': rentMax,
      'genderCategory': genderCategory,
      'sharingTypes': sharingTypes,
      'hasAc': hasAc,
      'hasNonAc': hasNonAc,
      'foodPreference': foodPreference,
      'amenities': amenities,
      'imageUrls': imageUrls,
      'isVisible': isVisible,
      'favouriteCount': favouriteCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'description': description,
    };
  }

  PgModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? address,
    double? latitude,
    double? longitude,
    double? rentMin,
    double? rentMax,
    String? genderCategory,
    List<String>? sharingTypes,
    bool? hasAc,
    bool? hasNonAc,
    String? foodPreference,
    List<String>? amenities,
    List<String>? imageUrls,
    bool? isVisible,
    int? favouriteCount,
    String? description,
    double? distanceKm,
    double? matchScore,
  }) {
    return PgModel(
      id: id ?? this.id,
      ownerUid: ownerUid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rentMin: rentMin ?? this.rentMin,
      rentMax: rentMax ?? this.rentMax,
      genderCategory: genderCategory ?? this.genderCategory,
      sharingTypes: sharingTypes ?? this.sharingTypes,
      hasAc: hasAc ?? this.hasAc,
      hasNonAc: hasNonAc ?? this.hasNonAc,
      foodPreference: foodPreference ?? this.foodPreference,
      amenities: amenities ?? this.amenities,
      imageUrls: imageUrls ?? this.imageUrls,
      isVisible: isVisible ?? this.isVisible,
      favouriteCount: favouriteCount ?? this.favouriteCount,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      description: description ?? this.description,
      distanceKm: distanceKm ?? this.distanceKm,
      matchScore: matchScore ?? this.matchScore,
    );
  }

  String get rentDisplay =>
      '₹${rentMin.toStringAsFixed(0)} - ₹${rentMax.toStringAsFixed(0)}/mo';

  String get featuresSummary {
    final parts = <String>[genderCategory];
    if (hasAc) parts.add('AC');
    if (hasNonAc) parts.add('Non-AC');
    parts.add('Food: $foodPreference');
    parts.addAll(sharingTypes.take(2));
    return parts.join(' • ');
  }
}
