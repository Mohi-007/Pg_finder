import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { user, owner }

enum OccupationType { student, employee, other }

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final DateTime? dob;
  final String gender;
  final UserRole role;
  final OccupationType? occupation;
  // Student fields
  final String? college;
  final String? course;
  final String? year;
  // Employee fields
  final String? experience;
  final String? company;
  // Preferences for Match Score
  final double? rentBudgetMin;
  final double? rentBudgetMax;
  final String? preferredGender;
  final bool? preferredAc;
  final String? preferredFood;
  final List<String>? preferredSharing;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDarkMode;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    this.dob,
    required this.gender,
    required this.role,
    this.occupation,
    this.college,
    this.course,
    this.year,
    this.experience,
    this.company,
    this.rentBudgetMin,
    this.rentBudgetMax,
    this.preferredGender,
    this.preferredAc,
    this.preferredFood,
    this.preferredSharing,
    this.photoUrl,
    required this.createdAt,
    required this.updatedAt,
    this.isDarkMode = false,
  });

  static DateTime? _parseDate(dynamic val) {
    if (val == null) return null;
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val);
    if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
    return null;
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      dob: _parseDate(map['dob']),
      gender: map['gender'] ?? '',
      role: map['role'] == 'owner' ? UserRole.owner : UserRole.user,
      occupation: _parseOccupation(map['occupation']),
      college: map['college'],
      course: map['course'],
      year: map['year'],
      experience: map['experience'],
      company: map['company'],
      rentBudgetMin: (map['rentBudgetMin'] as num?)?.toDouble(),
      rentBudgetMax: (map['rentBudgetMax'] as num?)?.toDouble(),
      preferredGender: map['preferredGender'],
      preferredAc: map['preferredAc'] as bool?,
      preferredFood: map['preferredFood'],
      preferredSharing: map['preferredSharing'] != null
          ? List<String>.from(map['preferredSharing'])
          : null,
      photoUrl: map['photoUrl'],
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      updatedAt: _parseDate(map['updatedAt']) ?? DateTime.now(),
      isDarkMode: map['isDarkMode'] ?? false,
    );
  }

  static OccupationType? _parseOccupation(String? value) {
    switch (value) {
      case 'student':
        return OccupationType.student;
      case 'employee':
        return OccupationType.employee;
      case 'other':
        return OccupationType.other;
      default:
        return null;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'dob': dob != null ? Timestamp.fromDate(dob!) : null,
      'gender': gender,
      'role': role == UserRole.owner ? 'owner' : 'user',
      'occupation': occupation?.name,
      'college': college,
      'course': course,
      'year': year,
      'experience': experience,
      'company': company,
      'rentBudgetMin': rentBudgetMin,
      'rentBudgetMax': rentBudgetMax,
      'preferredGender': preferredGender,
      'preferredAc': preferredAc,
      'preferredFood': preferredFood,
      'preferredSharing': preferredSharing,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isDarkMode': isDarkMode,
    };
  }

  Map<String, dynamic> toJsonMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'dob': dob?.toIso8601String(),
      'gender': gender,
      'role': role == UserRole.owner ? 'owner' : 'user',
      'occupation': occupation?.name,
      'college': college,
      'course': course,
      'year': year,
      'experience': experience,
      'company': company,
      'rentBudgetMin': rentBudgetMin,
      'rentBudgetMax': rentBudgetMax,
      'preferredGender': preferredGender,
      'preferredAc': preferredAc,
      'preferredFood': preferredFood,
      'preferredSharing': preferredSharing,
      'photoUrl': photoUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isDarkMode': isDarkMode,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? phone,
    String? address,
    DateTime? dob,
    String? gender,
    OccupationType? occupation,
    String? college,
    String? course,
    String? year,
    String? experience,
    String? company,
    double? rentBudgetMin,
    double? rentBudgetMax,
    String? preferredGender,
    bool? preferredAc,
    bool clearPreferredAc = false,
    String? preferredFood,
    bool clearPreferredFood = false,
    List<String>? preferredSharing,
    String? photoUrl,
    bool? isDarkMode,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      role: role,
      occupation: occupation ?? this.occupation,
      college: college ?? this.college,
      course: course ?? this.course,
      year: year ?? this.year,
      experience: experience ?? this.experience,
      company: company ?? this.company,
      rentBudgetMin: rentBudgetMin ?? this.rentBudgetMin,
      rentBudgetMax: rentBudgetMax ?? this.rentBudgetMax,
      preferredGender: preferredGender ?? this.preferredGender,
      preferredAc:
          clearPreferredAc ? null : (preferredAc ?? this.preferredAc),
      preferredFood:
          clearPreferredFood ? null : (preferredFood ?? this.preferredFood),
      preferredSharing: preferredSharing ?? this.preferredSharing,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}
