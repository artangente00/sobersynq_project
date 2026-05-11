class AngelNumberState {
  static final List<int> recent = <int>[];
  static final Set<int> favorites = <int>{};

  static void addRecent(int value) {
    recent.remove(value);
    recent.insert(0, value);
    if (recent.length > 12) {
      recent.removeLast();
    }
  }

  static bool toggleFavorite(int value) {
    if (favorites.contains(value)) {
      favorites.remove(value);
      return false;
    }
    favorites.add(value);
    return true;
  }

  static void removeRecent(int value) {
    recent.remove(value);
  }

  static void removeFavorite(int value) {
    favorites.remove(value);
  }

  static bool isFavorite(int value) => favorites.contains(value);
}
