import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/password_hasher.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// Coordinates user registration, cryptographic login, multi-account switching,
/// logout (preserving user folders intact), and per-account SQLite scoping.
class AuthService extends ChangeNotifier {
  AuthService({
    AccountStorageService? storage,
    SecureSessionStorage? sessionStorage,
    int? hashIterations,
  }) : _storage = storage ?? AccountStorageService.instance,
       _hashIterations = hashIterations ?? PasswordHasher.defaultIterations {
    _sessionStorage =
        sessionStorage ??
        SecureSessionStorage(
          fallbackDirectoryResolver: () => _cachedRootPath,
        );
  }

  static final AuthService instance = AuthService();

  final AccountStorageService _storage;
  final int _hashIterations;
  late final SecureSessionStorage _sessionStorage;

  String? _cachedRootPath;
  bool _initialized = false;
  List<UserAccount> _accounts = [];
  List<String> _signedInAccountIds = [];
  String? _activeAccountId;

  bool get isInitialized => _initialized;
  List<UserAccount> get allRegisteredAccounts => List.unmodifiable(_accounts);
  String? get activeAccountId => _activeAccountId;

  UserAccount? get currentAccount {
    if (_activeAccountId == null) return null;
    for (final a in _accounts) {
      if (a.id == _activeAccountId) return a;
    }
    return null;
  }

  List<UserAccount> get signedInAccounts {
    final byId = {for (final a in _accounts) a.id: a};
    return _signedInAccountIds
        .map((id) => byId[id])
        .whereType<UserAccount>()
        .toList();
  }

  Future<void> initialize() async {
    _cachedRootPath = await _storage.getRootDirectoryPath();
    await _loadRegistry();

    final savedActiveId = await _sessionStorage.readActiveAccountId();
    final savedSignedIn = await _sessionStorage.readSignedInAccountIds();

    final validSignedIn = <String>[];
    for (final id in savedSignedIn) {
      if (_accounts.any((a) => a.id == id) &&
          await _sessionStorage.hasSessionToken(id)) {
        validSignedIn.add(id);
      }
    }

    String? resolvedActiveId;
    if (savedActiveId != null &&
        _accounts.any((a) => a.id == savedActiveId) &&
        await _sessionStorage.hasSessionToken(savedActiveId)) {
      resolvedActiveId = savedActiveId;
      if (!validSignedIn.contains(resolvedActiveId)) {
        validSignedIn.add(resolvedActiveId);
      }
    }

    _signedInAccountIds = validSignedIn;
    _activeAccountId = resolvedActiveId;
    await _activateAccountScope(_activeAccountId);
    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadRegistry() async {
    final file = await _storage.registryFile();
    if (!await file.exists()) {
      _accounts = [];
      return;
    }
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw) as List<dynamic>;
      _accounts = decoded
          .whereType<Map<String, dynamic>>()
          .map(UserAccount.fromMap)
          .toList();
    } catch (_) {
      _accounts = [];
    }
  }

  Future<void> _saveRegistry() async {
    final file = await _storage.registryFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode(_accounts.map((a) => a.toMap()).toList()),
    );
  }

  Future<void> _activateAccountScope(String? accountId) async {
    _storage.setActiveAccountId(accountId);
    if (accountId == null) {
      await AppDatabase.instance.switchAccountDatabasePath(null);
      return;
    }
    final dbPath = await _storage.databasePathForAccount(accountId);
    await _storage.attachmentsDirectory(accountId);
    await _storage.cacheDirectory(accountId);
    await AppDatabase.instance.switchAccountDatabasePath(dbPath);
  }

  Future<bool> hasPendingLegacyDatabase() => _storage.hasPendingLegacyDatabase();

  Future<bool> attachLegacyDataToCurrentAccount() async {
    final active = currentAccount;
    if (active == null) return false;
    final migrated = await _storage.migrateLegacyDatabaseToAccount(active.id);
    if (migrated) {
      await _activateAccountScope(active.id);
      await _updateAccountRecord(
        active.copyWith(legacyMigrated: true, updatedAt: DateTime.now()),
      );
    }
    return migrated;
  }

  Future<void> dismissLegacyMigration() =>
      _storage.markLegacyMigrationDismissed();

  Future<UserAccount> signUp({
    required String username,
    required String password,
    required String email,
    required String fullName,
    int? age,
    DateTime? dateOfBirth,
    required String occupation,
    String? phoneCountryCode,
    String? phoneNumber,
    String? bioOrNotes,
    bool notify = true,
  }) async {
    _cachedRootPath ??= await _storage.getRootDirectoryPath();
    final cleanUsername = username.trim();
    final cleanEmail = email.trim();
    final cleanFullName = fullName.trim();
    final cleanOccupation = occupation.trim();

    if (cleanUsername.length < 3) {
      throw const AuthException('Username must be at least 3 characters.');
    }
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const AuthException('Please enter a valid Email ID.');
    }
    if (cleanFullName.isEmpty) {
      throw const AuthException('Please enter your Full Name.');
    }

    final duplicateUsername = _accounts.any(
      (a) => a.username.toLowerCase() == cleanUsername.toLowerCase(),
    );
    if (duplicateUsername) {
      throw const AuthException(
        'That username is already registered. Please sign in or pick another.',
      );
    }

    final duplicateEmail = _accounts.any(
      (a) => a.email.toLowerCase() == cleanEmail.toLowerCase(),
    );
    if (duplicateEmail) {
      throw const AuthException(
        'An account with this Email ID already exists.',
      );
    }

    final now = DateTime.now();
    final rng = Random.secure().nextInt(999999).toString().padLeft(6, '0');
    final safePrefix = cleanUsername
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id =
        '${safePrefix.isEmpty ? 'user' : safePrefix}_${now.millisecondsSinceEpoch}_$rng';

    final creds = PasswordHasher.hashPassword(
      password,
      iterations: _hashIterations,
    );

    final account = UserAccount(
      id: id,
      username: cleanUsername,
      fullName: cleanFullName,
      age: age,
      dateOfBirth: dateOfBirth,
      occupation: cleanOccupation.isEmpty ? 'Member' : cleanOccupation,
      email: cleanEmail,
      phoneCountryCode: phoneNumber != null && phoneNumber.trim().isNotEmpty
          ? (phoneCountryCode?.trim().isNotEmpty == true
                ? phoneCountryCode!.trim()
                : '+91')
          : null,
      phoneNumber: phoneNumber?.trim().isNotEmpty == true
          ? phoneNumber!.trim()
          : null,
      emailVerified: false,
      phoneVerified: false,
      bioOrNotes: bioOrNotes?.trim().isNotEmpty == true ? bioOrNotes!.trim() : null,
      passwordHash: creds.hash,
      passwordSalt: creds.salt,
      createdAt: now,
      updatedAt: now,
    );

    _accounts = [..._accounts, account];
    await _saveRegistry();

    await _sessionStorage.issueSessionToken(account.id);
    if (!_signedInAccountIds.contains(account.id)) {
      _signedInAccountIds = [..._signedInAccountIds, account.id];
    }
    _activeAccountId = account.id;
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);

    if (notify) {
      notifyListeners();
    }
    return account;
  }

  Future<UserAccount> signIn({
    required String username,
    required String password,
    bool notify = true,
  }) async {
    _cachedRootPath ??= await _storage.getRootDirectoryPath();
    final key = username.trim().toLowerCase();
    UserAccount? match;
    for (final a in _accounts) {
      if (a.username.toLowerCase() == key || a.email.toLowerCase() == key) {
        match = a;
        break;
      }
    }
    if (match == null) {
      throw const AuthException('No account found for that username or email.');
    }

    final ok = PasswordHasher.verifyPassword(
      password: password,
      storedHash: match.passwordHash,
      storedSalt: match.passwordSalt,
    );
    if (!ok) {
      throw const AuthException('Incorrect password. Please try again.');
    }

    await _sessionStorage.issueSessionToken(match.id);
    if (!_signedInAccountIds.contains(match.id)) {
      _signedInAccountIds = [..._signedInAccountIds, match.id];
    }
    _activeAccountId = match.id;
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);

    if (notify) {
      notifyListeners();
    }
    return match;
  }

  void notifyAuthListeners() => notifyListeners();

  Future<void> switchToAccount(String accountId) async {
    if (_activeAccountId == accountId) return;
    if (!_accounts.any((a) => a.id == accountId)) {
      throw const AuthException('Account not found.');
    }
    final hasToken = await _sessionStorage.hasSessionToken(accountId);
    if (!hasToken) {
      throw const AuthException(
        'Session expired for that account. Please sign in again.',
      );
    }

    _activeAccountId = accountId;
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);
    notifyListeners();
  }

  Future<void> updateProfile({
    String? fullName,
    int? age,
    bool clearAge = false,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? occupation,
    String? email,
    String? phoneCountryCode,
    String? phoneNumber,
    bool clearPhone = false,
    String? bioOrNotes,
  }) async {
    final active = currentAccount;
    if (active == null) return;

    final nextEmail = email?.trim() ?? active.email;
    final emailChanged = nextEmail.toLowerCase() != active.email.toLowerCase();

    final nextPhone = clearPhone ? null : (phoneNumber?.trim() ?? active.phoneNumber);
    final phoneChanged = nextPhone != active.phoneNumber;

    final updated = active.copyWith(
      fullName: fullName?.trim().isNotEmpty == true
          ? fullName!.trim()
          : active.fullName,
      age: age,
      clearAge: clearAge,
      dateOfBirth: dateOfBirth,
      clearDateOfBirth: clearDateOfBirth,
      occupation: occupation?.trim() ?? active.occupation,
      email: nextEmail,
      phoneCountryCode: phoneCountryCode ?? active.phoneCountryCode,
      phoneNumber: nextPhone,
      clearPhone: clearPhone,
      emailVerified: emailChanged ? false : active.emailVerified,
      phoneVerified: clearPhone
          ? false
          : (phoneChanged ? false : active.phoneVerified),
      bioOrNotes: bioOrNotes,
      updatedAt: DateTime.now(),
    );

    await _updateAccountRecord(updated);
  }

  Future<void> linkAndVerifyPhone({
    required String countryCode,
    required String phoneNumber,
    required bool verified,
  }) async {
    final active = currentAccount;
    if (active == null) return;
    await _updateAccountRecord(
      active.copyWith(
        phoneCountryCode: countryCode.trim(),
        phoneNumber: phoneNumber.trim(),
        phoneVerified: verified,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> markEmailVerified() async {
    final active = currentAccount;
    if (active == null) return;
    await _updateAccountRecord(
      active.copyWith(
        emailVerified: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> markPhoneVerified() async {
    final active = currentAccount;
    if (active == null) return;
    await _updateAccountRecord(
      active.copyWith(
        phoneVerified: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> _updateAccountRecord(UserAccount updated) async {
    _accounts = _accounts.map((a) => a.id == updated.id ? updated : a).toList();
    await _saveRegistry();
    notifyListeners();
  }

  /// Signs out of the active account ONLY: closes its DB handle, revokes its
  /// session token, NEVER deletes its account folder, and either switches to
  /// [switchToAccountIdIfAvailable] (optional) or returns to Welcome/Login.
  Future<void> logOutCurrentAccount({
    bool switchToAnotherIfAvailable = false,
  }) async {
    final loggingOutId = _activeAccountId;
    if (loggingOutId == null) return;

    await _sessionStorage.revokeSessionToken(loggingOutId);
    _signedInAccountIds =
        _signedInAccountIds.where((id) => id != loggingOutId).toList();
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);

    if (switchToAnotherIfAvailable && _signedInAccountIds.isNotEmpty) {
      _activeAccountId = _signedInAccountIds.first;
    } else {
      _activeAccountId = null;
    }
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);
    notifyListeners();
  }

  @visibleForTesting
  Future<void> resetForTesting() async {
    await AppDatabase.instance.close();
    _accounts = [];
    _signedInAccountIds = [];
    _activeAccountId = null;
    _initialized = false;
    _cachedRootPath = null;
    _storage.setActiveAccountId(null);
  }
}
