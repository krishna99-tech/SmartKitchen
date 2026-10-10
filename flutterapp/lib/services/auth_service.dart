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
    // Eagerly clear local state so the UI instantly navigates to login
    _signedIn = false;
    _idToken = null;
    notifyListeners();

    try {
      await Amplify.Auth.signOut(); // Removed globalSignOut which causes hanging
    } catch (e) {
      debugPrint('[Auth] signOut error: $e');
    }
  }

  // ── Get fresh token (Amplify auto-refreshes natively) ───────────────────
  Future<String?> freshToken({bool force = false}) async {
    if (!_signedIn) return null;
    try {
      final session = await Amplify.Auth.fetchAuthSession(
        options: FetchAuthSessionOptions(forceRefresh: force),
      ) as CognitoAuthSession;
      _idToken = session.userPoolTokensResult.value.idToken.raw;
      return _idToken;
    } catch (e) {
      debugPrint('[Auth] fetch session error: $e');
      return null;
    }
  }

  String? _localNameOverride;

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
      
      if (_localNameOverride != null) {
        info['name'] = _localNameOverride!;
      } else {
        final name = data['name']?.toString() ??
            '${data['given_name'] ?? ''} ${data['family_name'] ?? ''}'.trim();
        if (name.isNotEmpty) {
          info['name'] = name;
        } else if (data['cognito:username'] != null) {
          info['name'] = data['cognito:username'].toString();
        }
      }
      
      if (data['sub'] != null) info['userId'] = data['sub'].toString();
      
      // Extract original creation / joined timestamp if available
      final joinedEpoch = data['custom:created_at'] ?? data['auth_time'] ?? data['iat'];
      if (joinedEpoch != null) {
        info['joinedEpoch'] = joinedEpoch.toString();
      }
      return info;
    } catch (_) {
      return {};
    }
  }

  /// Returns the parsed DateTime when the account joined or authenticated.
  DateTime? get memberSinceDate {
    final info = userInfo();
    final epochStr = info['joinedEpoch'];
    if (epochStr == null) return null;
    final parsed = int.tryParse(epochStr);
    if (parsed != null) {
      // If in seconds (standard JWT timestamp), convert to ms
      final ms = parsed < 10000000000 ? parsed * 1000 : parsed;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }
    return DateTime.tryParse(epochStr);
  }

  // ── Group Checking ──────────────────────────────────────────────────────────
  List<String> get _userGroups {
    if (_idToken == null) return [];
    try {
      final parts = _idToken!.split('.');
      if (parts.length < 2) return [];
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final groups = data['cognito:groups'];
      if (groups is List) {
        return groups.map((e) => e.toString()).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  bool get isAdmin => _userGroups.contains('Admins');
  bool get isPremium => _userGroups.contains('Premium');

  // ── Update User Name ──────────────────────────────────────────────────────
  Future<bool> updateName(String newName) async {
    try {
      await Amplify.Auth.updateUserAttribute(
        userAttributeKey: AuthUserAttributeKey.name,
        value: newName,
      );
      _localNameOverride = newName;
      // The updated attribute will be included in the next token refresh.
      await freshToken(force: true);
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('[Auth] update name error: $e');
      return false;
    }
  }
}
