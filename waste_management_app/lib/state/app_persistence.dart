import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AppPersistence {
  static const _stateKey = 'waste_management_app_state_v1';

  Future<Map<String, dynamic>?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final savedState = preferences.getString(_stateKey);
    if (savedState == null) return null;

    final decoded = jsonDecode(savedState);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved application state is not an object.');
    }
    return decoded;
  }

  Future<void> save(Map<String, Object?> state) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_stateKey, jsonEncode(state));
    if (!saved) {
      throw StateError('The application state could not be saved.');
    }
  }
}
