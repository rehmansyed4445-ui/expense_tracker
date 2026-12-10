import 'package:shared_preferences/shared_preferences.dart';

class DismissedStore {
  static const _key = 'upcoming_dismissed_ids';
  Set<String> _ids = {};

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _ids = prefs.getStringList(_key)?.toSet() ?? {};
  }

  bool contains(String id) => _ids.contains(id);

  Future<void> add(String id) async {
    _ids.add(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids.toList());
  }

  Future<void> clear() async {
    _ids.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
