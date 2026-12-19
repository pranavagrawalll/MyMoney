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

/// Coordinates user registration, cryptographic login, password-enforced launch
/// unlock, multi-account switching, account deletion, and per-account DB scoping.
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
  String? _lastSignedInAccountId;

  bool get isInitialized => _initialized;
  List<UserAccount> get allRegisteredAccounts => List.unmodifiable(_accounts);
  String? get activeAccountId => _activeAccountId;
  String? get lastSignedInAccountId => _lastSignedInAccountId;

  /// Remembered user from previous launch — used ONLY to pre-select/display
  /// the last user on the Welcome/Login screen. Password is ALWAYS required.
  UserAccount? get rememberedAccount {
    final targetId = _lastSignedInAccountId;
    if (targetId == null) return null;
    for (final a in _accounts) {
      if (a.id == targetId) return a;
    }
    return null;
  }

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

  /// Initializes account metadata cleanly while enforcing password-gated entry:
  /// - Never auto-logs in from cached session tokens or active IDs.
  /// - Remembers [rememberedAccount] so the Welcome screen can pre-select it.
  /// - Keeps SQLite locked (`_activeAccountId = null`) until credentials pass.
  Future<void> initialize() async {
    _cachedRootPath = await _storage.getRootDirectoryPath();
    await _loadRegistry();

    final lastId = await _sessionStorage.readLastSignedInAccountId();
    final savedActiveId = await _sessionStorage.readActiveAccountId();
    final candidateId = (lastId != null && _accounts.any((a) => a.id == lastId))
        ? lastId
        : (savedActiveId != null && _accounts.any((a) => a.id == savedActiveId)
              ? savedActiveId
              : null);

    _lastSignedInAccountId = candidateId;
    if (candidateId != null) {
      await _sessionStorage.writeLastSignedInAccountId(candidateId);
    }

    // Security policy: NEVER auto-login on cold launch / restart. Clear any
    // previously active token pointer so password entry is always required.
    _signedInAccountIds = [];
    _activeAccountId = null;
    await _sessionStorage.writeActiveAccountId(null);
    await _sessionStorage.writeSignedInAccountIds(const []);
    await _activateAccountScope(null);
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
      if (raw.trim().isEmpty) {
        _accounts = [];
        return;
      }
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
    _lastSignedInAccountId = account.id;
    await _sessionStorage.writeLastSignedInAccountId(account.id);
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
    if (key.isEmpty || password.isEmpty) {
      throw const AuthException('Enter both username and password.');
    }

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
    _lastSignedInAccountId = match.id;
    await _sessionStorage.writeLastSignedInAccountId(match.id);
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);

    if (notify) {
      notifyListeners();
    }
    return match;
  }

  void notifyAuthListeners() => notifyListeners();

  /// Password-verified switch to another local profile (closes bypass loophole).
  Future<UserAccount> switchToAccountWithPassword({
    required String accountId,
    required String password,
  }) async {
    final target = _accounts.where((a) => a.id == accountId).firstOrNull;
    if (target == null) {
      throw const AuthException('Account not found.');
    }
    return signIn(username: target.username, password: password);
  }

  /// Internal helper allowing switch only among accounts authenticated with
  /// their password during this unlocked session.
  Future<void> switchToAccount(String accountId) async {
    if (_activeAccountId == accountId) return;
    if (!_accounts.any((a) => a.id == accountId)) {
      throw const AuthException('Account not found.');
    }
    if (!_signedInAccountIds.contains(accountId) ||
        !await _sessionStorage.hasSessionToken(accountId)) {
      throw const AuthException(
        'Password verification is required before switching to that account.',
      );
    }

    _activeAccountId = accountId;
    _lastSignedInAccountId = accountId;
    await _sessionStorage.writeLastSignedInAccountId(accountId);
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

    final nextPhone =
        clearPhone ? null : (phoneNumber?.trim() ?? active.phoneNumber);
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
  /// session token, preserves its vault folder intact, and returns cleanly
  /// to the password-gated Welcome/Login screen while remembering last user.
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
      _lastSignedInAccountId = _activeAccountId;
      await _sessionStorage.writeLastSignedInAccountId(_activeAccountId);
    } else {
      _activeAccountId = null;
    }
    await _sessionStorage.writeActiveAccountId(_activeAccountId);
    await _activateAccountScope(_activeAccountId);
    notifyListeners();
  }

  /// Permanently deletes ONLY the currently authenticated user's profile,
  /// credentials, session token, and dedicated vault directory after
  /// verifying their current password & explicit confirmation (`DELETE` or
  /// matching username). All other local accounts remain untouched.
  Future<void> deleteCurrentAccount({
    required String password,
    required String confirmationText,
  }) async {
    final target = currentAccount;
    if (target == null) {
      throw const AuthException('No active account is currently signed in.');
    }

    final confirm = confirmationText.trim();
    if (confirm.toUpperCase() != 'DELETE' &&
        confirm.toLowerCase() != target.username.toLowerCase()) {
      throw AuthException(
        'Type DELETE or your username (${target.username}) to confirm.',
      );
    }

    final validPassword = PasswordHasher.verifyPassword(
      password: password,
      storedHash: target.passwordHash,
      storedSalt: target.passwordSalt,
    );
    if (!validPassword) {
      throw const AuthException(
        'Incorrect password. Account deletion aborted.',
      );
    }

    final deletedId = target.id;
    await _activateAccountScope(null);
    await _storage.deleteAccountVault(deletedId);

    final remainingSignedIn =
        _signedInAccountIds.where((id) => id != deletedId).toList();
    final nextAccounts = _accounts.where((a) => a.id != deletedId).toList();
    final nextLastId = _lastSignedInAccountId == deletedId
        ? (nextAccounts.isNotEmpty ? nextAccounts.first.id : null)
        : _lastSignedInAccountId;

    await _sessionStorage.revokeSessionToken(deletedId);
    await _sessionStorage.writeSignedInAccountIds(remainingSignedIn);
    await _sessionStorage.writeActiveAccountId(null);
    if (_lastSignedInAccountId == deletedId) {
      await _sessionStorage.writeLastSignedInAccountId(nextLastId);
    }

    _accounts = nextAccounts;
    _signedInAccountIds = remainingSignedIn;
    _lastSignedInAccountId = nextLastId;
    await _saveRegistry();

    _activeAccountId = null;
    notifyListeners();
  }

  @visibleForTesting
  Future<void> resetForTesting() async {
    AppDatabase.setEnforceAccountScope(false);
    await AppDatabase.instance.close();
    _accounts = [];
    _signedInAccountIds = [];
    _activeAccountId = null;
    _lastSignedInAccountId = null;
    _initialized = false;
    _cachedRootPath = null;
    _storage.setActiveAccountId(null);
  }
}
