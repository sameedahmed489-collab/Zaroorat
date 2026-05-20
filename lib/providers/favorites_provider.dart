import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesState {
  final List<String> favoriteWorkers;
  final List<String> favoriteServices;

  FavoritesState({this.favoriteWorkers = const [], this.favoriteServices = const []});

  FavoritesState copyWith({List<String>? favoriteWorkers, List<String>? favoriteServices}) {
    return FavoritesState(
      favoriteWorkers: favoriteWorkers ?? this.favoriteWorkers,
      favoriteServices: favoriteServices ?? this.favoriteServices,
    );
  }
}

class FavoritesNotifier extends Notifier<FavoritesState> {
  @override
  FavoritesState build() {
    _loadFavorites();
    return FavoritesState();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final workers = prefs.getStringList('favoriteWorkers') ?? [];
    final services = prefs.getStringList('favoriteServices') ?? [];
    state = state.copyWith(favoriteWorkers: workers, favoriteServices: services);
  }

  Future<void> toggleWorker(String providerId) async {
    final prefs = await SharedPreferences.getInstance();
    final workers = List<String>.from(state.favoriteWorkers);
    if (workers.contains(providerId)) {
      workers.remove(providerId);
    } else {
      workers.add(providerId);
    }
    await prefs.setStringList('favoriteWorkers', workers);
    state = state.copyWith(favoriteWorkers: workers);
  }

  Future<void> toggleService(String serviceName) async {
    final prefs = await SharedPreferences.getInstance();
    final services = List<String>.from(state.favoriteServices);
    if (services.contains(serviceName)) {
      services.remove(serviceName);
    } else {
      services.add(serviceName);
    }
    await prefs.setStringList('favoriteServices', services);
    state = state.copyWith(favoriteServices: services);
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, FavoritesState>(() {
  return FavoritesNotifier();
});
