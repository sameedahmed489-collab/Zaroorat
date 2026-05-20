import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app_colors.dart';
import '../../providers/favorites_provider.dart';
import '../../database/firebase_service.dart';
import '../widgets/translated_text.dart';
import '../widgets/provider_avatar.dart';
import 'provider_detail_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  final bool isUrdu;
  const FavoritesScreen({super.key, this.isUrdu = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final favs = ref.watch(favoritesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF131313) : AppColors.background,
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : AppColors.surface,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: TranslatedText(
            'Favorites',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
            tabs: const [
              Tab(child: TranslatedText('Workers')),
              Tab(child: TranslatedText('Services')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildWorkersTab(context, favs.favoriteWorkers, isDark, isUrdu, ref),
            _buildServicesTab(context, favs.favoriteServices, isDark, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkersTab(BuildContext context, List<String> workerIds, bool isDark, bool isUrdu, WidgetRef ref) {
    if (workerIds.isEmpty) {
      return Center(
        child: TranslatedText(
          'No favorite workers yet.\nTap the heart icon on a worker to add them here!',
          textAlign: TextAlign.center,
          style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
        ),
      );
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: FirebaseService.streamProviders(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
        
        // Match favorited IDs with actual provider data
        final allProviders = snapshot.data!;
        final favProviders = allProviders.where((p) => workerIds.contains(p['id'])).toList();

        if (favProviders.isEmpty) {
          return Center(
            child: TranslatedText(
              'No matching workers found in database.',
              textAlign: TextAlign.center,
              style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: favProviders.length,
          itemBuilder: (context, index) {
            final provider = favProviders[index];
            return GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProviderDetailScreen(
                      provider: provider,
                      isUrdu: isUrdu,
                    ),
                  ),
                );
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    ProviderAvatar(
                      name: provider['name'] ?? '',
                      photoUrl: provider['photoUrl'],
                      radius: 30,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TranslatedText(
                            provider['name'] ?? '',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          TranslatedText(
                            provider['service'] ?? '',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.star, color: Colors.orange, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                '${provider['rating'] ?? 0.0}',
                                style: TextStyle(
                                  color: isDark ? Colors.white70 : Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.favorite, color: Colors.green),
                      onPressed: () {
                        ref.read(favoritesProvider.notifier).toggleWorker(provider['id']);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildServicesTab(BuildContext context, List<String> services, bool isDark, WidgetRef ref) {
    if (services.isEmpty) {
      return Center(
        child: TranslatedText(
          'No favorite services yet.\nTap the heart icon on a service to add it here!',
          textAlign: TextAlign.center,
          style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      itemBuilder: (context, index) {
        final serviceName = services[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                blurRadius: 5,
              ),
            ],
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.accent,
              child: Icon(Icons.build, color: Colors.black),
            ),
            title: TranslatedText(
              serviceName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.favorite, color: Colors.green),
              onPressed: () {
                ref.read(favoritesProvider.notifier).toggleService(serviceName);
              },
            ),
          ),
        );
      },
    );
  }
}
