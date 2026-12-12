import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';

/// A login problem the user can act on, already in Romanian.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Login with Supabase (email + password). Screens use only this class, never
/// Supabase directly, so the rest of the app doesn't care how login works.
///
/// When Supabase is not configured ([kLoginEnabled] is false) the app runs
/// without accounts: [isSignedIn] is false and the login screen is skipped.
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  bool _ready = false;

  /// Testing only (the Laborator app and tests): accounts kept in memory.
  FakeAccounts? _fake;

  /// Switches to [FakeAccounts] instead of Supabase. Every screen works the
  /// same, including the Romanian error messages, but nothing leaves the phone.
  void useFakeAccounts({Duration delay = const Duration(milliseconds: 700)}) {
    _fake = FakeAccounts(delay: delay);
    sessionVersion.value++;
  }

  /// Goes up when the user signs in or out, so the app can switch screens.
  final ValueNotifier<int> sessionVersion = ValueNotifier(0);

  /// Call once in `main()`, before `runApp`. Safe when login is disabled.
  Future<void> init() async {
    if (!kLoginEnabled || _ready) return;
    try {
      await Supabase.initialize(url: kSupabaseUrl, publishableKey: kSupabasePublishableKey);
      _ready = true;
      // Covers token refresh failures and sign-outs from elsewhere too.
      Supabase.instance.client.auth.onAuthStateChange
          .listen((_) => sessionVersion.value++);
    } catch (e) {
      // A wrong URL must not crash the app: it falls back to no login.
      debugPrint('Supabase init failed: $e');
    }
  }

  bool get isEnabled => _ready || _fake != null;

  Session? get _session =>
      _ready ? Supabase.instance.client.auth.currentSession : null;

  bool get isSignedIn =>
      _fake != null ? _fake!.signedInEmail != null : _session != null;

  String? get email => _fake != null ? _fake!.signedInEmail : _session?.user.email;

  /// For `Authorization: Bearer <token>` (see `docs/api-contract.md`).
  /// Pass `() => AuthService.instance.accessToken` to `HttpApiService`.
  String? get accessToken => _fake != null
      ? (_fake!.signedInEmail == null ? null : 'fake-token')
      : _session?.accessToken;

  /// Returns normally when signed in. Throws [AuthFailure] otherwise.
  Future<void> signIn({required String email, required String password}) {
    final fake = _fake;
    if (fake != null) return _run(() => fake.signIn(email.trim(), password));
    return _run(() => Supabase.instance.client.auth
        .signInWithPassword(email: email.trim(), password: password));
  }

  /// Creates the account. If the Supabase project asks for email confirmation
  /// there is no session yet, and the user is told to check the inbox.
  Future<void> signUp({required String email, required String password}) async {
    final fake = _fake;
    if (fake != null) {
      await _run(() => fake.signUp(email.trim(), password));
    } else {
      await _run(() => Supabase.instance.client.auth
          .signUp(email: email.trim(), password: password));
    }
    if (!isSignedIn) {
      throw const AuthFailure(
          'Ți-am trimis un email de confirmare. Confirmă-l, apoi intră în cont.');
    }
  }

  Future<void> signOut() async {
    final fake = _fake;
    if (fake != null) {
      fake.signedInEmail = null;
      sessionVersion.value++;
      return;
    }
    if (!_ready) return;
    await Supabase.instance.client.auth.signOut();
    sessionVersion.value++;
  }

  Future<void> _run(Future<Object?> Function() call) async {
    if (!isEnabled) {
      throw const AuthFailure('Login-ul nu e configurat în această versiune.');
    }
    try {
      await call();
      sessionVersion.value++;
    } on AuthException catch (e) {
      debugPrint('Auth error: ${e.statusCode} ${e.message}');
      throw AuthFailure(messageForAuthError(e.message));
    } catch (e) {
      debugPrint('Auth error: $e');
      throw const AuthFailure('Nu am putut contacta serverul. Verifică internetul.');
    }
  }
}

/// Supabase answers in English; the user reads Romanian.
@visibleForTesting
String messageForAuthError(String message) {
  final lower = message.toLowerCase();
  if (lower.contains('invalid login credentials')) {
    return 'Email sau parolă greșită.';
  }
  if (lower.contains('already registered') || lower.contains('already exists')) {
    return 'Există deja un cont cu acest email. Intră în cont.';
  }
  if (lower.contains('email not confirmed')) {
    return 'Confirmă-ți întâi emailul (verifică inbox-ul).';
  }
  if (lower.contains('password')) {
    return 'Parola trebuie să aibă cel puțin 6 caractere.';
  }
  if (lower.contains('email')) {
    return 'Adresa de email nu pare validă.';
  }
  return 'Nu a mers. Mai încearcă.';
}

/// In-memory accounts for testing login without Supabase. It throws the same
/// errors Supabase does (in English), so the Romanian translation in
/// [messageForAuthError] is exercised too.
///
/// - `test@hermes.ro` / `parola123` already exists;
/// - an email starting with `offline` behaves like no internet;
/// - a new email containing `confirm` needs email confirmation.
class FakeAccounts {
  FakeAccounts({this.delay = const Duration(milliseconds: 700)});

  static const demoEmail = 'test@hermes.ro';
  static const demoPassword = 'parola123';

  /// Long enough to see the mascot "thinking" on the login screen.
  final Duration delay;

  final Map<String, String> _passwords = {demoEmail: demoPassword};

  String? signedInEmail;

  Future<void> signIn(String email, String password) async {
    await _networkCall(email);
    if (_passwords[email] != password) {
      throw AuthException('Invalid login credentials');
    }
    signedInEmail = email;
  }

  Future<void> signUp(String email, String password) async {
    await _networkCall(email);
    if (_passwords.containsKey(email)) {
      throw AuthException('User already registered');
    }
    if (password.length < 6) {
      throw AuthException('Password should be at least 6 characters');
    }
    _passwords[email] = password;
    // Like a Supabase project with "Confirm email" on: account, no session.
    if (!email.contains('confirm')) signedInEmail = email;
  }

  Future<void> _networkCall(String email) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (email.startsWith('offline')) throw Exception('No internet (fake)');
  }
}
