import 'package:shared_preferences/shared_preferences.dart';

class HighScoreStorage {
  static const String _keyHighScore = 'high_score';

  Future<int> loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyHighScore) ?? 0;
  }

  Future<int> saveIfHigher(int currentScore) async {
    final prefs = await SharedPreferences.getInstance();
    final best = prefs.getInt(_keyHighScore) ?? 0;
    if (currentScore > best) {
      await prefs.setInt(_keyHighScore, currentScore);
      return currentScore;
    }
    return best;
  }
}
