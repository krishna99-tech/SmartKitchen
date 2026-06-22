import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';

/// Handles AWS Cognito authentication via Amplify
class KAuthService extends ChangeNotifier {
  bool       _signedIn   = false;
  String?    _idToken;

  bool get isSignedIn => _signedIn;

  KAuthService() {
    Amplify.Hub.listen(HubChannel.Auth, (AuthHubEvent event) {
      if (event.type == AuthHubEventType.signedIn || 
          event.type == AuthHubEventType.signedOut) {
        restore();
      }
    });
  }

  // ── Boot: restore previous session ────────────────────────────────────────
  Future<void> restore() async {
    try {
      final session = await Amplify.Auth.fetchAuthSession();
      _signedIn = session.isSignedIn;
      if (_signedIn) {
        final cognitoSession = session as CognitoAuthSession;
        _idToken = cognitoSession.userPoolTokensResult.value.idToken.raw;
      }
    } catch (e) {
      debugPrint('[Auth] Restore error: $e');
      _signedIn = false;
    }
    notifyListeners();
  }

  // ── Sign out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    try {
      await Amplify.Auth.signOut();
    } catch (e) {
      debugPrint('[Auth] signOut error: $e');
    }
    _signedIn = false;
    _idToken = null;
    notifyListeners();
  }

  // ── Get fresh token (Amplify auto-refreshes natively) ───────────────────
  Future<String?> freshToken() async {
    if (!_signedIn) return null;
    try {
      final session = await Amplify.Auth.fetchAuthSession() as CognitoAuthSession;
      _idToken = session.userPoolTokensResult.value.idToken.raw;
      return _idToken;
    } catch (e) {
      debugPrint('[Auth] fetch session error: $e');
      return null;
    }
  }

  // ── Fetch user info from JWT payload ──────────────────────────────────────────
  Map<String, String> userInfo() {
    if (_idToken == null) return {};
    try {
      final parts = _idToken!.split('.');
      if (parts.length < 2) return {};
      final payload =
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final info = <String, String>{};
      if (data['email'] != null) info['email'] = data['email'].toString();
      final name = data['name']?.toString() ??
          '${data['given_name'] ?? ''} ${data['family_name'] ?? ''}'.trim();
      if (name.isNotEmpty) info['name'] = name;
      else if (data['cognito:username'] != null) {
        info['name'] = data['cognito:username'].toString();
      }
      return info;
    } catch (_) {
      return {};
    }
  }
}
