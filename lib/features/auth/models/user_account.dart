import 'dart:convert';
import 'dart:typed_data';

import 'package:mymoney/features/auth/models/age_calculator.dart';

/// Immutable user profile and credential metadata for a local MyMoney account.
///
/// Passwords are never stored in plain text; only the cryptographic PBKDF2 hash
/// (`passwordHash`) and random per-account salt (`passwordSalt`) are persisted.
class UserAccount {
  final String id;
  final String username;
  final String fullName;
  final DateTime? dateOfBirth;
  final String occupation;
  final String email;
  final String? phoneCountryCode;
  final String? phoneNumber;
  final bool emailVerified;
  final bool phoneVerified;
  final String? bioOrNotes;
  final String? avatarBase64;
  final String passwordHash;
  final String passwordSalt;
  final bool legacyMigrated;
  final String? cloudUserId;
  final String? termsVersion;
  final DateTime? termsAcceptedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserAccount({
    required this.id,
    required this.username,
    required this.fullName,
    this.dateOfBirth,
    required this.occupation,
    required this.email,
    this.phoneCountryCode,
    this.phoneNumber,
    this.emailVerified = false,
    this.phoneVerified = false,
    this.bioOrNotes,
    this.avatarBase64,
    required this.passwordHash,
    required this.passwordSalt,
    this.legacyMigrated = false,
    this.cloudUserId,
    this.termsVersion,
    this.termsAcceptedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  int? get age => calculateAge(dateOfBirth);

  Uint8List? get avatarBytes {
    final raw = avatarBase64?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = base64Decode(raw);
      return decoded.isEmpty ? null : decoded;
    } catch (_) {
      return null;
    }
  }

  bool get hasAvatar => avatarBytes != null;

  String get initials {
    final trimmed = fullName.trim().isNotEmpty
        ? fullName.trim()
        : username.trim();
    if (trimmed.isEmpty) return 'MM';
    final parts = trimmed
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  String get formattedPhone {
    final phone = phoneNumber?.trim() ?? '';
    if (phone.isEmpty) return '';
    final cc = (phoneCountryCode ?? '+91').trim();
    return cc.isEmpty ? phone : '$cc $phone';
  }

  /// Phone number in the E.164 format required by SMS OTP providers.
  ///
  /// [formattedPhone] is intentionally human-readable and contains a space
  /// between the country code and local number. It must never be sent to the
  /// provider API.
  String get e164Phone {
    final localDigits = (phoneNumber ?? '').replaceAll(RegExp(r'\D'), '');
    if (localDigits.isEmpty) return '';
    final countryDigits = (phoneCountryCode ?? '+91').replaceAll(
      RegExp(r'\D'),
      '',
    );
    return countryDigits.isEmpty
        ? '+$localDigits'
        : '+$countryDigits$localDigits';
  }

  bool get hasPhone => (phoneNumber?.trim().isNotEmpty ?? false);

  String get maskedPhone {
    final raw = phoneNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
    if (raw.isEmpty) return '+91 ••••• •••••';
    final cc = (phoneCountryCode ?? '+91').trim();
    if (raw.length <= 4) return '$cc •••$raw';
    final prefix = raw.substring(0, 2);
    final suffix = raw.substring(raw.length - 3);
    return '$cc $prefix••• ••$suffix';
  }

  String get maskedEmail {
    final trimmed = email.trim();
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 1) return trimmed;
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex);
    final keep = local.length >= 3 ? 2 : 1;
    return '${local.substring(0, keep)}${'•' * (local.length - keep).clamp(2, 6)}$domain';
  }

  UserAccount copyWith({
    String? username,
    String? fullName,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? occupation,
    String? email,
    String? phoneCountryCode,
    String? phoneNumber,
    bool clearPhone = false,
    bool? emailVerified,
    bool? phoneVerified,
    String? bioOrNotes,
    bool clearBioOrNotes = false,
    String? avatarBase64,
    bool clearAvatar = false,
    String? passwordHash,
    String? passwordSalt,
    bool? legacyMigrated,
    String? cloudUserId,
    String? termsVersion,
    DateTime? termsAcceptedAt,
    DateTime? updatedAt,
  }) {
    return UserAccount(
      id: id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      occupation: occupation ?? this.occupation,
      email: email ?? this.email,
      phoneCountryCode: clearPhone
          ? null
          : (phoneCountryCode ?? this.phoneCountryCode),
      phoneNumber: clearPhone ? null : (phoneNumber ?? this.phoneNumber),
      emailVerified: emailVerified ?? this.emailVerified,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      bioOrNotes: clearBioOrNotes ? null : (bioOrNotes ?? this.bioOrNotes),
      avatarBase64: clearAvatar ? null : (avatarBase64 ?? this.avatarBase64),
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      legacyMigrated: legacyMigrated ?? this.legacyMigrated,
      cloudUserId: cloudUserId ?? this.cloudUserId,
      termsVersion: termsVersion ?? this.termsVersion,
      termsAcceptedAt: termsAcceptedAt ?? this.termsAcceptedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'fullName': fullName,
      'age': age,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'occupation': occupation,
      'email': email,
      'phoneCountryCode': phoneCountryCode,
      'phoneNumber': phoneNumber,
      'emailVerified': emailVerified,
      'phoneVerified': phoneVerified,
      'bioOrNotes': bioOrNotes,
      'avatarBase64': avatarBase64,
      'passwordHash': passwordHash,
      'passwordSalt': passwordSalt,
      'legacyMigrated': legacyMigrated,
      'cloudUserId': cloudUserId,
      'termsVersion': termsVersion,
      'termsAcceptedAt': termsAcceptedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserAccount.fromMap(Map<String, dynamic> map) {
    return UserAccount(
      id: map['id'] as String,
      username: map['username'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      dateOfBirth: map['dateOfBirth'] != null
          ? DateTime.tryParse(map['dateOfBirth'] as String)
          : null,
      occupation: map['occupation'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phoneCountryCode: map['phoneCountryCode'] as String?,
      phoneNumber: map['phoneNumber'] as String?,
      emailVerified: map['emailVerified'] as bool? ?? false,
      phoneVerified: map['phoneVerified'] as bool? ?? false,
      bioOrNotes: map['bioOrNotes'] as String?,
      avatarBase64: map['avatarBase64'] as String?,
      passwordHash: map['passwordHash'] as String? ?? '',
      passwordSalt: map['passwordSalt'] as String? ?? '',
      legacyMigrated: map['legacyMigrated'] as bool? ?? false,
      cloudUserId: map['cloudUserId'] as String?,
      termsVersion: map['termsVersion'] as String?,
      termsAcceptedAt: DateTime.tryParse(
        map['termsAcceptedAt'] as String? ?? '',
      ),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(map['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory UserAccount.fromJson(String raw) =>
      UserAccount.fromMap(jsonDecode(raw) as Map<String, dynamic>);
}
