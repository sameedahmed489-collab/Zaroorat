import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../database/firebase_service.dart';
import '../app_colors.dart';
import '../utils/responsive.dart';
import '../widgets/provider_card.dart';
import '../widgets/translated_text.dart';
import 'provider_detail_screen.dart';

class CategoryProvidersScreen extends StatefulWidget {
  final String category;
  final String? selectedCity;
  final Position? userPos;

  const CategoryProvidersScreen({
    super.key,
    required this.category,
    this.selectedCity,
    this.userPos,
  });

  @override
  State<CategoryProvidersScreen> createState() =>
      _CategoryProvidersScreenState();
}

class _CategoryProvidersScreenState extends State<CategoryProvidersScreen> {
  Position? _currentPos;

  @override
  void initState() {
    super.initState();
    _currentPos = widget.userPos;
    if (_currentPos == null) {
      _getUserLocation();
    }
  }

  Future<void> _getUserLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
      if (mounted) {
        setState(() => _currentPos = pos);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: TranslatedText(
          widget.category,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: FirebaseService.streamByCategory(widget.category),
        builder: (context, snap) {
          if (!snap.hasData) {
            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 5,
              itemBuilder: (context, index) => _ShimmerCard(),
            );
          }

          final rawList = snap.data ?? [];
          final combined = rawList.where((p) {
            if (widget.selectedCity == null) return true;
            final target = widget.selectedCity!.toLowerCase();
            final cityVal = p['city']?.toString().toLowerCase() ?? '';
            final locVal = p['location']?.toString().toLowerCase() ?? '';
            return cityVal.contains(target) || locVal.contains(target);
          }).toList();

          if (combined.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  TranslatedText(
                    'No worker found',
                    style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: Responsive.fontSize(context, 16),
                    ),
                  ),
                ],
              ),
            );
          }

          if (_currentPos != null) {
            combined.sort((a, b) {
              final distA = Geolocator.distanceBetween(
                _currentPos!.latitude,
                _currentPos!.longitude,
                (a['lat'] ?? 0.0).toDouble(),
                (a['lng'] ?? 0.0).toDouble(),
              );
              final distB = Geolocator.distanceBetween(
                _currentPos!.latitude,
                _currentPos!.longitude,
                (b['lat'] ?? 0.0).toDouble(),
                (b['lng'] ?? 0.0).toDouble(),
              );
              return distA.compareTo(distB);
            });
          }

          final isMobile = Responsive.isMobile(context);

          if (isMobile) {
            return RefreshIndicator(
              color: AppColors.accent,
              onRefresh: _getUserLocation,
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 12, bottom: 24),
                itemCount: combined.length,
                itemBuilder: (context, index) {
                  final provider = combined[index];
                  return ProviderCard(
                    provider: provider,
                    userPosition: _currentPos,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProviderDetailScreen(provider: provider),
                      ),
                    ),
                  );
                },
              ),
            );
          } else {
            int crossAxisCount = Responsive.gridColumns(context);
            return RefreshIndicator(
              color: AppColors.accent,
              onRefresh: _getUserLocation,
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  childAspectRatio: 0.82,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: combined.length,
                itemBuilder: (context, index) {
                  final provider = combined[index];
                  return ProviderCard(
                    provider: provider,
                    userPosition: _currentPos,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProviderDetailScreen(provider: provider),
                      ),
                    ),
                  );
                },
              ),
            );
          }
        },
      ),
    );
  }
}

// ─── Shimmer placeholder card ──────────────────────────────────────────────────
class _ShimmerCard extends StatefulWidget {
  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey[800]! : Colors.grey[300]!;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        return Opacity(
          opacity: _anim.value,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            height: 140,
            decoration: BoxDecoration(
              color: baseColor,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        );
      },
    );
  }
}
