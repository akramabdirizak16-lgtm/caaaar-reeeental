import 'package:supabase_flutter/supabase_flutter.dart';

const supabaseUrl = 'https://kawlfwdmfoaufhektedo.supabase.co';
const supabasePublishableKey = 'sb_publishable_b52nBgSk1OghBZQW6Q2pFw_B1ruwntw';

class RentalSessionStorage extends LocalStorage {
  final SharedPreferencesLocalStorage _persistent =
      SharedPreferencesLocalStorage(
        persistSessionKey: 'northstar_supabase_session',
      );
  bool _rememberSession = true;

  Future<void> setRememberSession(bool remember) async {
    _rememberSession = remember;
    if (!remember) await _persistent.removePersistedSession();
  }

  @override
  Future<void> initialize() => _persistent.initialize();

  @override
  Future<bool> hasAccessToken() => _persistent.hasAccessToken();

  @override
  Future<String?> accessToken() => _persistent.accessToken();

  @override
  Future<void> removePersistedSession() => _persistent.removePersistedSession();

  @override
  Future<void> persistSession(String persistSessionString) => _rememberSession
      ? _persistent.persistSession(persistSessionString)
      : Future<void>.value();
}
