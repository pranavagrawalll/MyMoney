import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:mymoney/database/app_database.dart';
import 'package:mymoney/features/auth/models/age_calculator.dart';
import 'package:mymoney/features/auth/models/user_account.dart';
import 'package:mymoney/features/auth/services/account_storage_service.dart';
import 'package:mymoney/features/auth/services/password_hasher.dart';
import 'package:mymoney/features/auth/services/secure_session_storage.dart';
import 'package:mymoney/features/news/services/finance_news_preferences.dart';
import 'package:mymoney/services/refund_mode_preferences.dart';
import 'package:mymoney/services/tutorial_preferences.dart';
import 'package:mymoney/features/security/services/app_lock_service.dart';
import 'package:mymoney/features/sync/models/cloud_sync_config.dart';
import 'package:mymoney/features/sync/services/cloud_sync_service.dart';
import 'package:mymoney/features/sync/services/supabase_auth_bridge.dart';
import 'package:mymoney/services/input_sanitizer.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class EmailVerificationRequiredException extends AuthException {
  const EmailVerificationRequiredException(this.account)
    : super('Verify your email address to continue.');

  final UserAccount account;
}

/// Coordinates user registration, cryptographic login, password-enforced launch
/// unlock, multi-account switching, account deletion, and per-account DB scoping.
class AuthService extends ChangeNotifier {
  AuthService({
    AccountStorageService? storage,
    SecureSessionStorage? sessionStorage,
    int? hashIterations,
    http.Client? cloudHttpClient,
    CloudSyncService? cloudSyncService,
  }) : _storage = storage ?? AccountStorageService.instance,
       _hashIterations = hashIterations ?? PasswordHasher.defaultIterations,
       _cloudBridge = SupabaseAuthBridge(client: cloudHttpClient),
       _syncServiceOverride = cloudSyncService {
    _sessionStorage =
        sessionStorage ??
        SecureSessionStorage(fallbackDirectoryResolver: () => _cachedRootPath);
  }

  static final AuthService instance = AuthService();

  final AccountStorageService _storage;
  final int _hashIterations;
  final SupabaseAuthBridge _cloudBridge;
  final CloudSyncService? _syncServiceOverride;
  late final SecureSessionStorage _sessionStorage;

  String? _cachedRootPath;
  bool _initialized = false;
  List<UserAccount> _accounts = [];
  List<String> _signedInAccountIds = [];
  String? _activeAccountId;
  String? _lastSignedInAccountId;
  String? _pendingEmailVerificationAccountId;
  VoidCallback? _pendingCloudMaintenance;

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

  /// Initializes account metadata cleanly:
  /// - When [restorePersistentSession] is `true` (used by `MyMoneyApp` on
  ///   launch), keeps verified users signed in across app restarts whenever a
  ///   valid persisted session token exists, while relying on the separate
  ///   [AppLockService] Passkey/PIN gate to unlock the UI.
  /// - When `false` (default for raw unit tests), enforces password-gated entry
  ///   while keeping [rememberedAccount] pre-selected.
  Future<void> initialize({bool restorePersistentSession = false}) async {
    _cachedRootPath = await _storage.getRootDirectoryPath();
    await _loadRegistry();

    final config = await CloudSyncConfig.load();
    for (final account in _accounts.where(
      (account) => !account.emailVerified,
    )) {
      final session = await _sessionStorage.readCloudSession(account.id);
      if (session != null) {
        await _cloudBridge.signOut(
          accessToken: session.accessToken,
          config: config,
        );
      }
      await _sessionStorage.clearCloudSession(account.id);
      await _sessionStorage.revokeSessionToken(account.id);
    }

    final lastId = await _sessionStorage.readLastSignedInAccountId();
    final savedActiveId = await _sessionStorage.readActiveAccountId();
    final candidateId =
        (savedActiveId != null && _accounts.any((a) => a.id == savedActiveId))
        ? savedActiveId
        : (lastId != null && _accounts.any((a) => a.id == lastId)
              ? lastId
              : null);

    _lastSignedInAccountId = candidateId;
    if (candidateId != null) {
      await _sessionStorage.writeLastSignedInAccountId(candidateId);
    }

    if (restorePersistentSession && savedActiveId != null && candidateId == savedActiveId) {
      final matched = _accounts.where((a) => a.id == savedActiveId).firstOrNull;
      final hasToken = await _sessionStorage.hasSessionToken(savedActiveId);
      if (matched != null && matched.emailVerified && hasToken) {
        final savedSignedIn = await _sessionStorage.readSignedInAccountIds();
        _signedInAccountIds = savedSignedIn.contains(savedActiveId)
            ? savedSignedIn
            : [savedActiveId, ...savedSignedIn];
        _activeAccountId = savedActiveId;
        await _activateAccountScope(_activeAccountId);
        _initialized = true;
        notifyListeners();
        return;
      }
    }

    _signedInAccountIds = [];
    _activeAccountId = null;
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);
    await _sessionStorage.writeActiveAccountId(null);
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

  Future<void> _activateAuthenticatedAccount(
    UserAccount account, {
    bool notify = true,
  }) async {
    await _sessionStorage.issueSessionToken(account.id);
    final nextSignedIn = _signedInAccountIds.contains(account.id)
        ? _signedInAccountIds
        : [..._signedInAccountIds, account.id];
    await _sessionStorage.writeLastSignedInAccountId(account.id);
    await _sessionStorage.writeSignedInAccountIds(nextSignedIn);
    await _sessionStorage.writeActiveAccountId(account.id);
    // Activate the account's isolated SQLite scope before exposing the new
    // currentAccount so no rebuild or listener can hit an un-scoped database.
    await _activateAccountScope(account.id);
    _signedInAccountIds = nextSignedIn;
    _activeAccountId = account.id;
    _lastSignedInAccountId = account.id;
    if (notify) notifyListeners();
  }

  Future<bool> hasPendingLegacyDatabase() =>
      _storage.hasPendingLegacyDatabase();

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
    DateTime? dateOfBirth,
    required String occupation,
    String? phoneCountryCode,
    String? phoneNumber,
    String? bioOrNotes,
    String? termsVersion,
    DateTime? termsAcceptedAt,
    bool notify = true,
  }) async {
    _cachedRootPath ??= await _storage.getRootDirectoryPath();
    final usernameError = InputSanitizer.validateUsername(username);
    if (usernameError != null) {
      throw AuthException(usernameError);
    }
    final passwordError = InputSanitizer.validatePassword(
      password,
      isSignUp: true,
    );
    if (passwordError != null) {
      throw AuthException(passwordError);
    }
    final emailError = InputSanitizer.validateEmail(email);
    if (emailError != null) {
      throw AuthException(emailError);
    }
    if (InputSanitizer.containsDangerousPayload(fullName) ||
        InputSanitizer.containsDangerousPayload(occupation) ||
        (bioOrNotes != null &&
            InputSanitizer.containsDangerousPayload(bioOrNotes))) {
      throw const AuthException(
        'Invalid script or HTML characters detected in profile details.',
      );
    }

    final cleanUsername = username.trim();
    final cleanEmail = email.trim();
    final cleanFullName = InputSanitizer.sanitizeDisplayText(fullName);
    final cleanOccupation = InputSanitizer.sanitizeDisplayText(occupation);
    final computedAge = calculateAge(dateOfBirth);

    if (dateOfBirth != null && computedAge == null) {
      throw const AuthException('Date of birth cannot be in the future.');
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
      bioOrNotes: bioOrNotes?.trim().isNotEmpty == true
          ? bioOrNotes!.trim()
          : null,
      termsVersion: termsVersion,
      termsAcceptedAt: termsAcceptedAt,
      passwordHash: creds.hash,
      passwordSalt: creds.salt,
      createdAt: now,
      updatedAt: now,
    );

    _accounts = [..._accounts, account];
    await _saveRegistry();
    _lastSignedInAccountId = account.id;
    await _sessionStorage.writeLastSignedInAccountId(account.id);
    _pendingEmailVerificationAccountId = account.id;
    return account;
  }

  Future<UserAccount> _createPendingCloudAccount({
    required String email,
    required String password,
  }) async {
    final now = DateTime.now();
    final baseUsername = email
        .split('@')
        .first
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_');
    final usernamePrefix = baseUsername.isEmpty ? 'member' : baseUsername;
    var username = usernamePrefix;
    while (_accounts.any(
      (account) => account.username.toLowerCase() == username,
    )) {
      username =
          '${usernamePrefix}_${Random.secure().nextInt(999999).toString().padLeft(6, '0')}';
    }
    final credentials = PasswordHasher.hashPassword(
      password,
      iterations: _hashIterations,
    );
    final account = UserAccount(
      id: '${username}_${now.millisecondsSinceEpoch}',
      username: username,
      fullName: username,
      email: email.trim(),
      occupation: 'Member',
      emailVerified: false,
      passwordHash: credentials.hash,
      passwordSalt: credentials.salt,
      createdAt: now,
      updatedAt: now,
    );
    _accounts = [..._accounts, account];
    await _saveRegistry();
    _lastSignedInAccountId = account.id;
    _pendingEmailVerificationAccountId = account.id;
    await _sessionStorage.writeLastSignedInAccountId(account.id);
    return account;
  }

  Future<UserAccount> signIn({
    required String username,
    required String password,
    bool notify = true,
    bool deferCloudMaintenance = false,
  }) async {
    final configFuture = CloudSyncConfig.load();
    _cachedRootPath ??= await _storage.getRootDirectoryPath();
    final idError = InputSanitizer.validateUsername(username, allowEmail: true);
    if (idError != null) {
      throw AuthException(idError);
    }
    final pwError = InputSanitizer.validatePassword(password);
    if (pwError != null) {
      throw AuthException(pwError);
    }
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

    final config = await configFuture;

    // New device restore path: sign in with registered Email + Password via cloud.
    if (match == null) {
      if (key.contains('@') && config.hasSupabase) {
        CloudAuthSession? cloudSession;
        try {
          cloudSession = await _cloudBridge.signInWithPassword(
            email: username.trim(),
            password: password,
            config: config,
          );
        } on SupabaseEmailNotConfirmedException {
          final pending = await _createPendingCloudAccount(
            email: username.trim(),
            password: password,
          );
          throw EmailVerificationRequiredException(pending);
        }
        if (cloudSession != null &&
            cloudSession.userId.isNotEmpty &&
            cloudSession.accessToken.isNotEmpty) {
          final remoteProfile = await _cloudBridge.fetchUserProfile(
            cloudUserId: cloudSession.userId,
            accessToken: cloudSession.accessToken,
            config: config,
          );
          final resolvedEmail =
              (remoteProfile?['email'] as String?)?.trim() ?? username.trim();
          final rawUsername = (remoteProfile?['username'] as String?)?.trim();
          final resolvedUsername =
              (rawUsername != null && rawUsername.isNotEmpty)
              ? rawUsername
              : resolvedEmail.split('@').first;
          final resolvedFullName =
              (remoteProfile?['full_name'] as String?)?.trim() ??
              resolvedUsername;
          final now = DateTime.now();
          final emailIsConfirmed = cloudSession.emailConfirmedAt != null;
          final rng = Random.secure()
              .nextInt(999999)
              .toString()
              .padLeft(6, '0');
          final safePrefix = resolvedUsername
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
              .replaceAll(RegExp(r'^_+|_+$'), '');
          final localId =
              '${safePrefix.isEmpty ? 'user' : safePrefix}_${now.millisecondsSinceEpoch}_$rng';
          final creds = PasswordHasher.hashPassword(
            password,
            iterations: _hashIterations,
          );
          match = UserAccount(
            id: localId,
            username: resolvedUsername,
            fullName: resolvedFullName,
            dateOfBirth: remoteProfile?['date_of_birth'] != null
                ? DateTime.tryParse(remoteProfile!['date_of_birth'].toString())
                : null,
            occupation:
                (remoteProfile?['occupation'] as String?)?.trim() ?? 'Member',
            email: resolvedEmail,
            phoneCountryCode: remoteProfile?['phone_country_code'] as String?,
            phoneNumber: remoteProfile?['phone_number'] as String?,
            emailVerified: emailIsConfirmed,
            phoneVerified: remoteProfile?['phone_verified'] as bool? ?? false,
            bioOrNotes: remoteProfile?['bio_or_notes'] as String?,
            passwordHash: creds.hash,
            passwordSalt: creds.salt,
            cloudUserId: cloudSession.userId,
            createdAt: now,
            updatedAt: now,
          );
          _accounts = [..._accounts, match];
          await _saveRegistry();
          if (!emailIsConfirmed) {
            _pendingEmailVerificationAccountId = match.id;
            await _cloudBridge.signOut(
              accessToken: cloudSession.accessToken,
              config: config,
            );
            throw EmailVerificationRequiredException(match);
          }
          await _sessionStorage.writeCloudSession(match.id, cloudSession);
          if (config.profileSettingsSyncEnabled) {
            final rawSettings = remoteProfile?['profile_settings'];
            if (rawSettings is Map) {
              final settingsMap = Map<String, dynamic>.from(rawSettings);
              await FinanceNewsPreferences.instance.applyProfileSettings(
                settingsMap,
                accountId: match.id,
              );
              await RefundModePreferences.instance.applyProfileSettings(
                settingsMap,
                accountId: match.id,
              );
              await TutorialPreferences.instance.applyProfileSettings(
                settingsMap,
                accountId: match.id,
              );
            }
          }
        }
      }
      if (match == null) {
        throw AuthException(
          key.contains('@') ? 'No account found or incorrect password.' : 'Account not found locally. On a new device, sign in with your registered Email ID.',
        );
      }
    } else {
      final ok = await compute(_verifyLocalPassword, {
        'password': password,
        'storedHash': match.passwordHash,
        'storedSalt': match.passwordSalt,
      });
      if (!ok) {
        throw const AuthException('Incorrect password. Please try again.');
      }
    }

    if (!match.emailVerified) {
      _pendingEmailVerificationAccountId = match.id;
      throw EmailVerificationRequiredException(match);
    }

    // Cloud accounts are created only after the user completes email OTP;
    // password sign-in must never send a confirmation-link email implicitly.
    CloudAuthSession? cloudSession;
    if (match.cloudUserId?.isNotEmpty == true) {
      cloudSession = await _cloudBridge.signInWithPassword(
        email: match.email,
        password: password,
        config: config,
      );
    }
    if (config.hasSupabase && match.cloudUserId?.isNotEmpty == true) {
      if (cloudSession == null ||
          cloudSession.accessToken.trim().isEmpty ||
          cloudSession.userId != match.cloudUserId) {
        final storedSession = await _sessionStorage.readCloudSession(match.id);
        if (storedSession != null &&
            storedSession.refreshToken.trim().isNotEmpty) {
          final refreshedSession = await _cloudBridge.refreshSession(
            refreshToken: storedSession.refreshToken,
            config: config,
          );
          if (refreshedSession != null &&
              refreshedSession.userId == match.cloudUserId &&
              refreshedSession.accessToken.trim().isNotEmpty) {
            cloudSession = refreshedSession;
          }
        }
      }
      if (cloudSession == null ||
          cloudSession.accessToken.trim().isEmpty ||
          cloudSession.userId != match.cloudUserId) {
        throw const AuthException(
          'Could not establish a Supabase session. Check your connection and sign in again.',
        );
      }
    }
    var accountActivated = false;
    if (cloudSession != null &&
        cloudSession.userId.isNotEmpty &&
        cloudSession.accessToken.isNotEmpty) {
      if (cloudSession.emailConfirmedAt == null) {
        final unverifiedAccount = match.copyWith(emailVerified: false);
        _accounts = _accounts
            .map(
              (account) =>
                  account.id == match!.id ? unverifiedAccount : account,
            )
            .toList();
        await _saveRegistry();
        await _cloudBridge.signOut(
          accessToken: cloudSession.accessToken,
          config: config,
        );
        await cancelEmailVerification(match.id, notify: false);
        _pendingEmailVerificationAccountId = match.id;
        throw EmailVerificationRequiredException(unverifiedAccount);
      }
      if (match.cloudUserId != cloudSession.userId) {
        match = match.copyWith(
          cloudUserId: cloudSession.userId,
          updatedAt: DateTime.now(),
        );
        _accounts = _accounts
            .map((a) => a.id == match!.id ? match : a)
            .toList();
        await _saveRegistry();
      }
      if (config.profileSettingsSyncEnabled) {
        final remoteProfile = await _cloudBridge.fetchUserProfile(
          cloudUserId: cloudSession.userId,
          accessToken: cloudSession.accessToken,
          config: config,
        );
        final rawSettings = remoteProfile?['profile_settings'];
        if (rawSettings is Map) {
          final settingsMap = Map<String, dynamic>.from(rawSettings);
          await FinanceNewsPreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
          await RefundModePreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
          await TutorialPreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
        }
      }
      await _sessionStorage.writeCloudSession(match.id, cloudSession);
      await _activateAuthenticatedAccount(match, notify: false);
      accountActivated = true;
      if (deferCloudMaintenance) {
        _pendingCloudMaintenance = () =>
            _scheduleCloudMaintenance(match!, cloudSession!, config);
      } else {
        await _maintainCloudAccount(match, cloudSession, config);
      }
    }

    if (!accountActivated) {
      await _activateAuthenticatedAccount(match, notify: false);
    }

    if (notify) {
      notifyListeners();
    }
    return match;
  }

  /// Finds a locally registered account by username/email, falling back to
  /// [rememberedAccount] when [usernameOrEmail] is empty.
  UserAccount? findLocalAccount(String usernameOrEmail) {
    final key = usernameOrEmail.trim().toLowerCase();
    if (key.isEmpty) return rememberedAccount;
    for (final a in _accounts) {
      if (a.username.toLowerCase() == key || a.email.toLowerCase() == key) {
        return a;
      }
    }
    return null;
  }

  /// Returns true only when a Passkey / biometric lock is enrolled on this
  /// device for the matching local account (or [rememberedAccount]).
  Future<bool> isPasskeyAvailableFor({
    String usernameOrEmail = '',
    AppLockService? appLockService,
  }) async {
    final match = findLocalAccount(usernameOrEmail);
    if (match == null) return false;
    final lock = appLockService ?? AppLockService.instance;
    return lock.isEnrolledForAccount(match.id);
  }

  /// Signs in using an enrolled device Passkey / biometric verification,
  /// restoring the Supabase session cleanly and activating account scope.
  Future<UserAccount> signInWithPasskey({
    String usernameOrEmail = '',
    AppLockService? appLockService,
    bool notify = true,
    bool deferCloudMaintenance = false,
  }) async {
    final config = await CloudSyncConfig.load();
    _cachedRootPath ??= await _storage.getRootDirectoryPath();
    final match = findLocalAccount(usernameOrEmail);
    if (match == null) {
      throw const AuthException(
        'No account found on this device for Passkey sign-in.',
      );
    }
    if (!match.emailVerified) {
      _pendingEmailVerificationAccountId = match.id;
      throw EmailVerificationRequiredException(match);
    }

    final lock = appLockService ?? AppLockService.instance;
    final enrolled = await lock.isEnrolledForAccount(match.id);
    if (!enrolled) {
      throw const AuthException(
        'Passkey is not set up for this account on this device.',
      );
    }

    final ok = await lock.authenticateForSignIn(accountId: match.id);
    if (!ok) {
      throw const AuthException(
        'Passkey sign-in was cancelled or failed. Please try again.',
      );
    }

    CloudAuthSession? cloudSession;
    if (config.hasSupabase && match.cloudUserId?.isNotEmpty == true) {
      final storedSession = await _sessionStorage.readCloudSession(match.id);
      if (storedSession != null &&
          storedSession.refreshToken.trim().isNotEmpty) {
        final refreshed = await _cloudBridge.refreshSession(
          refreshToken: storedSession.refreshToken,
          config: config,
        );
        if (refreshed != null &&
            refreshed.userId == match.cloudUserId &&
            refreshed.accessToken.trim().isNotEmpty) {
          cloudSession = refreshed;
        }
      }
      cloudSession ??= storedSession;
      if (cloudSession == null ||
          cloudSession.accessToken.trim().isEmpty ||
          cloudSession.userId != match.cloudUserId) {
        throw const AuthException(
          'Could not restore your cloud session. Please sign in with your password once.',
        );
      }
    }

    if (cloudSession != null &&
        cloudSession.userId.isNotEmpty &&
        cloudSession.accessToken.isNotEmpty) {
      if (config.profileSettingsSyncEnabled) {
        final remoteProfile = await _cloudBridge.fetchUserProfile(
          cloudUserId: cloudSession.userId,
          accessToken: cloudSession.accessToken,
          config: config,
        );
        final rawSettings = remoteProfile?['profile_settings'];
        if (rawSettings is Map) {
          final settingsMap = Map<String, dynamic>.from(rawSettings);
          await FinanceNewsPreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
          await RefundModePreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
          await TutorialPreferences.instance.applyProfileSettings(
            settingsMap,
            accountId: match.id,
          );
        }
      }
      await _sessionStorage.writeCloudSession(match.id, cloudSession);
      await _activateAuthenticatedAccount(match, notify: false);
      if (deferCloudMaintenance) {
        _pendingCloudMaintenance = () =>
            _scheduleCloudMaintenance(match, cloudSession!, config);
      } else {
        await _maintainCloudAccount(match, cloudSession, config);
      }
    } else {
      await _activateAuthenticatedAccount(match, notify: false);
    }

    if (notify) {
      notifyListeners();
    }
    return match;
  }

  void runDeferredCloudMaintenance() {
    final schedule = _pendingCloudMaintenance;
    _pendingCloudMaintenance = null;
    schedule?.call();
  }

  void _scheduleCloudMaintenance(
    UserAccount account,
    CloudAuthSession session,
    CloudSyncConfig config,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maintainCloudAccount(account, session, config));
    });
  }

  Future<void> _maintainCloudAccount(
    UserAccount account,
    CloudAuthSession session,
    CloudSyncConfig config,
  ) async {
    try {
      await _cloudBridge.upsertUserProfile(
        account: account,
        cloudUserId: session.userId,
        accessToken: session.accessToken,
        config: config,
      );
    } catch (error) {
      debugPrint('MYMONEY PROFILE SYNC ERROR: $error');
    }

    if (!config.autoSyncEnabled) return;
    try {
      final syncService = _syncServiceOverride ?? CloudSyncService.instance;
      syncService.attachActiveAccount(account, configOverride: config);
      await syncService.syncNow(account: account, configOverride: config);
      unawaited(
        syncService.startRealtimeSubscription(
          account: account,
          configOverride: config,
        ),
      );
    } catch (error) {
      debugPrint('MYMONEY POST-SIGN-IN SYNC ERROR: $error');
    }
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
    final target = _accounts.firstWhere((account) => account.id == accountId);
    if (!target.emailVerified) {
      throw EmailVerificationRequiredException(target);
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
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? occupation,
    String? email,
    String? phoneCountryCode,
    String? phoneNumber,
    bool clearPhone = false,
    String? bioOrNotes,
    String? avatarBase64,
    bool clearAvatar = false,
  }) async {
    final active = currentAccount;
    if (active == null) return;
    if (dateOfBirth != null && calculateAge(dateOfBirth) == null) {
      throw const AuthException('Date of birth cannot be in the future.');
    }

    final nextEmail = email?.trim() ?? active.email;
    final emailChanged = nextEmail.toLowerCase() != active.email.toLowerCase();

    final nextPhone = clearPhone
        ? null
        : (phoneNumber?.trim() ?? active.phoneNumber);
    final phoneChanged = nextPhone != active.phoneNumber;

    final updated = active.copyWith(
      fullName: fullName?.trim().isNotEmpty == true
          ? fullName!.trim()
          : active.fullName,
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
      avatarBase64: avatarBase64,
      clearAvatar: clearAvatar,
      updatedAt: DateTime.now(),
    );

    await _updateAccountRecord(updated);
  }

  Future<void> updateAvatar({
    String? avatarBase64,
    bool clearAvatar = false,
  }) async {
    final active = currentAccount;
    if (active == null) return;
    final updated = active.copyWith(
      avatarBase64: avatarBase64,
      clearAvatar: clearAvatar,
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

  Future<void> markEmailVerified({
    String? accountId,
    String? cloudUserId,
    String? accessToken,
    String? refreshToken,
    DateTime? emailConfirmedAt,
    bool notify = true,
  }) async {
    final targetId =
        accountId ?? _activeAccountId ?? _pendingEmailVerificationAccountId;
    if (targetId == null) return;
    final target = _accounts
        .where((account) => account.id == targetId)
        .firstOrNull;
    if (target == null) return;
    if (cloudUserId != null &&
        cloudUserId.isNotEmpty &&
        (emailConfirmedAt == null || accessToken?.isNotEmpty != true)) {
      throw const AuthException(
        'Supabase did not confirm this email address. Please verify it again.',
      );
    }
    final updated = target.copyWith(
      emailVerified: true,
      cloudUserId: cloudUserId ?? target.cloudUserId,
      updatedAt: DateTime.now(),
    );
    _accounts = _accounts
        .map((account) => account.id == updated.id ? updated : account)
        .toList();
    await _saveRegistry();
    if (cloudUserId != null &&
        cloudUserId.isNotEmpty &&
        accessToken != null &&
        accessToken.isNotEmpty) {
      final session = CloudAuthSession(
        userId: cloudUserId,
        accessToken: accessToken,
        refreshToken: refreshToken ?? '',
        emailConfirmedAt: emailConfirmedAt,
      );
      await _sessionStorage.writeCloudSession(updated.id, session);
      final config = await CloudSyncConfig.load();
      await _cloudBridge.upsertUserProfile(
        account: updated,
        cloudUserId: cloudUserId,
        accessToken: accessToken,
        config: config,
      );
      if (config.autoSyncEnabled) {
        final syncSvc = _syncServiceOverride ?? CloudSyncService.instance;
        syncSvc.attachActiveAccount(updated, configOverride: config);
        await syncSvc.syncNow(account: updated, configOverride: config);
        unawaited(
          syncSvc.startRealtimeSubscription(
            account: updated,
            configOverride: config,
          ),
        );
      }
    }
    _pendingEmailVerificationAccountId = null;
    await _activateAuthenticatedAccount(updated, notify: false);
    if (notify) notifyListeners();
  }

  Future<void> cancelEmailVerification(
    String accountId, {
    bool notify = true,
  }) async {
    final config = await CloudSyncConfig.load();
    final session = await _sessionStorage.readCloudSession(accountId);
    if (session != null) {
      await _cloudBridge.signOut(
        accessToken: session.accessToken,
        config: config,
      );
    }
    await _sessionStorage.clearCloudSession(accountId);
    await _sessionStorage.revokeSessionToken(accountId);
    _signedInAccountIds = _signedInAccountIds
        .where((id) => id != accountId)
        .toList();
    await _sessionStorage.writeSignedInAccountIds(_signedInAccountIds);
    _pendingEmailVerificationAccountId = null;
    if (_activeAccountId == accountId) {
      _activeAccountId = null;
      await _sessionStorage.writeActiveAccountId(null);
      await _activateAccountScope(null);
    }
    if (notify) notifyListeners();
  }

  Future<void> markPhoneVerified() async {
    final active = currentAccount;
    if (active == null) return;
    final updated = active.copyWith(
      phoneVerified: true,
      updatedAt: DateTime.now(),
    );
    await _updateAccountRecord(updated);
    final session = await activeCloudSession();
    if (session == null) return;
    await _cloudBridge.upsertUserProfile(
      account: updated,
      cloudUserId: session.userId,
      accessToken: session.accessToken,
      config: await CloudSyncConfig.load(),
    );
  }

  /// Changes a password only after local and Supabase password verification.
  /// The local PBKDF2 credential is updated after the remote update succeeds.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final account = currentAccount;
    if (account == null) {
      throw const AuthException('Sign in before changing your password.');
    }
    if (!PasswordHasher.verifyPassword(
      password: currentPassword,
      storedHash: account.passwordHash,
      storedSalt: account.passwordSalt,
    )) {
      throw const AuthException('Your current password is incorrect.');
    }
    if (newPassword.length < 8) {
      throw const AuthException(
        'Use at least 8 characters for your new password.',
      );
    }
    final config = await CloudSyncConfig.load();
    if (!config.hasSupabase) {
      throw const AuthException(
        'Cloud sign-in is required to change your password.',
      );
    }
    final verified = await _cloudBridge.signInWithPassword(
      email: account.email,
      password: currentPassword,
      config: config,
    );
    if (verified == null || verified.accessToken.isEmpty) {
      throw const AuthException(
        'We could not verify your current password online.',
      );
    }
    await _cloudBridge.updatePassword(
      accessToken: verified.accessToken,
      newPassword: newPassword,
      config: config,
    );
    final updatedCredentials = PasswordHasher.hashPassword(
      newPassword,
      iterations: _hashIterations,
    );
    await _updateAccountRecord(
      account.copyWith(
        passwordHash: updatedCredentials.hash,
        passwordSalt: updatedCredentials.salt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<CloudAuthSession?> activeCloudSession() async {
    final accountId = _activeAccountId;
    if (accountId == null) return null;
    final session = await _sessionStorage.readCloudSession(accountId);
    if (session == null) return null;
    if (session.accessToken.isNotEmpty &&
        !_isAccessTokenExpired(session.accessToken)) {
      return session;
    }
    return refreshActiveCloudSession();
  }

  Future<CloudAuthSession?> refreshActiveCloudSession() async {
    final accountId = _activeAccountId;
    if (accountId == null) return null;
    final session = await _sessionStorage.readCloudSession(accountId);
    if (session == null || session.refreshToken.trim().isEmpty) return null;
    final refreshed = await _cloudBridge.refreshSession(
      refreshToken: session.refreshToken,
      config: await CloudSyncConfig.load(),
    );
    if (refreshed == null ||
        refreshed.userId != session.userId ||
        refreshed.accessToken.isEmpty) {
      return null;
    }
    await _sessionStorage.writeCloudSession(accountId, refreshed);
    return refreshed;
  }

  bool _isAccessTokenExpired(String accessToken) {
    try {
      final parts = accessToken.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic> || payload['exp'] is! num) {
        return false;
      }
      final expiry = DateTime.fromMillisecondsSinceEpoch(
        (payload['exp'] as num).toInt() * 1000,
        isUtc: true,
      );
      return !expiry.isAfter(
        DateTime.now().toUtc().add(const Duration(seconds: 30)),
      );
    } catch (_) {
      return false;
    }
  }

  Future<List<TotpFactor>> listTotpFactors() async {
    final session = await _activeCloudSession();
    final config = await CloudSyncConfig.load();
    return _cloudBridge.listTotpFactors(
      accessToken: session.accessToken,
      config: config,
    );
  }

  Future<TotpEnrollment> enrollTotp() async {
    final session = await _activeCloudSession();
    final config = await CloudSyncConfig.load();
    return _cloudBridge.enrollTotp(
      accessToken: session.accessToken,
      config: config,
    );
  }

  Future<void> verifyTotpEnrollment({
    required String factorId,
    required String code,
  }) async {
    final session = await _activeCloudSession();
    final config = await CloudSyncConfig.load();
    final challengeId = await _cloudBridge.createTotpChallenge(
      factorId: factorId,
      accessToken: session.accessToken,
      config: config,
    );
    await _cloudBridge.verifyTotp(
      factorId: factorId,
      challengeId: challengeId,
      code: code,
      accessToken: session.accessToken,
      config: config,
    );
  }

  Future<void> unenrollTotp(String factorId) async {
    final session = await _activeCloudSession();
    final config = await CloudSyncConfig.load();
    await _cloudBridge.unenrollTotp(
      factorId: factorId,
      accessToken: session.accessToken,
      config: config,
    );
  }

  Future<CloudAuthSession> _activeCloudSession() async {
    final accountId = _activeAccountId;
    if (accountId == null) {
      throw const AuthException(
        'Sign in before managing two-factor authentication.',
      );
    }
    final session = await _sessionStorage.readCloudSession(accountId);
    if (session == null || session.accessToken.isEmpty) {
      throw const AuthException(
        'Verify your email and sign in again before enabling two-factor authentication.',
      );
    }
    return session;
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

    final syncService = _syncServiceOverride ?? CloudSyncService.instance;
    final activeAcc = currentAccount;
    if (activeAcc != null && activeAcc.id == loggingOutId) {
      await syncService.flushPendingSync(
        account: activeAcc,
        timeout: const Duration(seconds: 4),
      );
    }
    syncService.detachActiveAccount();

    final cloudSession = await _sessionStorage.readCloudSession(loggingOutId);
    if (cloudSession != null) {
      await _cloudBridge.signOut(
        accessToken: cloudSession.accessToken,
        config: await CloudSyncConfig.load(),
      );
    }
    await _sessionStorage.revokeSessionToken(loggingOutId);
    await _sessionStorage.clearCloudSession(loggingOutId);
    _signedInAccountIds = _signedInAccountIds
        .where((id) => id != loggingOutId)
        .toList();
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
    bool notify = true,
  }) async {
    final target = currentAccount;
    _validateAccountDeletion(
      target: target,
      password: password,
      confirmationText: confirmationText,
    );
    final activeTarget = target!;
    final deletedId = activeTarget.id;
    final cloudSession = await _sessionStorage.readCloudSession(deletedId);
    if (cloudSession != null &&
        cloudSession.userId.isNotEmpty &&
        cloudSession.accessToken.isNotEmpty) {
      final config = await CloudSyncConfig.load();
      await _cloudBridge.deleteUserCloudData(
        cloudUserId: cloudSession.userId,
        accessToken: cloudSession.accessToken,
        config: config,
      );
    }

    await _activateAccountScope(null);
    await _storage.deleteAccountVault(deletedId);

    final remainingSignedIn = _signedInAccountIds
        .where((id) => id != deletedId)
        .toList();
    final nextAccounts = _accounts.where((a) => a.id != deletedId).toList();
    final nextLastId = _lastSignedInAccountId == deletedId
        ? (nextAccounts.isNotEmpty ? nextAccounts.first.id : null)
        : _lastSignedInAccountId;

    await _sessionStorage.revokeSessionToken(deletedId);
    await _sessionStorage.clearCloudSession(deletedId);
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
    if (notify) notifyListeners();
  }

  /// Performs the local deletion checks before the confirmation overlay is
  /// dismissed. The actual deletion can then safely notify app state after
  /// that overlay and Account route have unmounted.
  void validateCurrentAccountDeletion({
    required String password,
    required String confirmationText,
  }) => _validateAccountDeletion(
    target: currentAccount,
    password: password,
    confirmationText: confirmationText,
  );

  void _validateAccountDeletion({
    required UserAccount? target,
    required String password,
    required String confirmationText,
  }) {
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
    if (!PasswordHasher.verifyPassword(
      password: password,
      storedHash: target.passwordHash,
      storedSalt: target.passwordSalt,
    )) {
      throw const AuthException(
        'Incorrect password. Account deletion aborted.',
      );
    }
  }

  /// Verifies [password] against the currently active account's stored hash
  /// without mutating session state or navigating away.
  Future<bool> verifyCurrentAccountPassword(String password) async {
    final active = currentAccount;
    if (active == null || password.isEmpty) return false;
    return compute(_verifyLocalPassword, {
      'password': password,
      'storedHash': active.passwordHash,
      'storedSalt': active.passwordSalt,
    });
  }

  @visibleForTesting
  Future<void> resetForTesting() async {
    AppDatabase.setEnforceAccountScope(false);
    await AppDatabase.instance.close();
    _accounts = [];
    _signedInAccountIds = [];
    _activeAccountId = null;
    _lastSignedInAccountId = null;
    _pendingEmailVerificationAccountId = null;
    _pendingCloudMaintenance = null;
    _initialized = false;
    _cachedRootPath = null;
    _storage.setActiveAccountId(null);
  }
}

bool _verifyLocalPassword(Map<String, String> credentials) =>
    PasswordHasher.verifyPassword(
      password: credentials['password']!,
      storedHash: credentials['storedHash']!,
      storedSalt: credentials['storedSalt']!,
    );
