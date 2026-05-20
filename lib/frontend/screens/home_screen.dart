import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/theme_provider.dart';
import '../../backend/services/translation_service.dart';
import 'package:provider/provider.dart' as provider;
import '../../providers/favorites_provider.dart';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';
import '../../app_colors.dart';
import 'bookings_screen.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'category_providers_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;
  String? _selectedCity;
  final TextEditingController _searchController = TextEditingController();
  Position? _userPos;
  bool _showAllCategories = false;

  @override
  void initState() {
    super.initState();
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
      if (mounted) setState(() => _userPos = pos);
    } catch (_) {}
  }

  void _showCityFilter() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const TranslatedText(
                    'Select City',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    title: const Text(
                      'All Cities',
                      style: TextStyle(color: Colors.white70),
                    ),
                    leading: Icon(
                      _selectedCity == null
                          ? Icons.check_circle
                          : Icons.location_city,
                      color: _selectedCity == null
                          ? Colors.amber
                          : Colors.white54,
                    ),
                    onTap: () {
                      setState(() => _selectedCity = null);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  ..._cities.map(
                    (city) => ListTile(
                      title: Text(
                        city,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      leading: Icon(
                        _selectedCity == city
                            ? Icons.check_circle
                            : Icons.location_city,
                        color: _selectedCity == city
                            ? Colors.amber
                            : Colors.white54,
                      ),
                      onTap: () {
                        setState(() => _selectedCity = city);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static const _categories = [
    ('AC Repair', Icons.ac_unit),
    ('Plumber', Icons.plumbing),
    ('Electrician', Icons.electrical_services),
    ('Tutor', Icons.school),
    ('Beautician', Icons.face_retouching_natural),
    ('Mechanic', Icons.directions_car),
    ('Painter', Icons.format_paint),
    ('Others', Icons.more_horiz),
  ];

  static const _popularServices = [
    {
      'name': 'AC Repair',
      'imageUrl':
          'https://plus.unsplash.com/premium_photo-1683134512538-7b390d0adc9e?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Plumber',
      'imageUrl':
          'https://images.unsplash.com/photo-1584622650111-993a426fbf0a?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Electrician',
      'imageUrl':
          'https://images.unsplash.com/photo-1621905251918-48416bd8575a?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Tutor',
      'imageUrl':
          'https://images.unsplash.com/photo-1577896851231-70ef18881754?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Beautician',
      'imageUrl':
          'https://images.unsplash.com/photo-1560066984-138dadb4c035?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Mechanic',
      'imageUrl':
          'https://images.unsplash.com/photo-1619642751034-765dfdf7c58e?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Painter',
      'imageUrl':
          'https://images.unsplash.com/photo-1562259949-e8e7689d7828?q=80&w=600&auto=format&fit=crop',
    },
    {
      'name': 'Others',
      'imageUrl':
          'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?q=80&w=600&auto=format&fit=crop',
    },
  ];

  static const _cities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Quetta',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _tab == 0
          ? AppBar(
              backgroundColor: Colors.black,
              elevation: 0,
              titleSpacing: 0,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              title: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    // Branding Image
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'web/screen.png',
                          width: 40,
                          height: 40,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Curved Search Bar Container
                    Expanded(
                      child: Container(
                        height: 44,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF2C2C2C)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: FutureBuilder<String>(
                          future: provider.Provider.of<TranslationService>(
                            context,
                            listen: false,
                          ).translate('Search services, workers...'),
                          builder: (context, snapshot) {
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            return TextField(
                              controller: _searchController,
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText:
                                    snapshot.data ??
                                    'Search services, workers...',
                                hintStyle: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.black38,
                                  fontSize: 13,
                                ),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        final media = MediaQuery.of(context).size;
                        const double menuWidth = 260;
                        const double menuTopOffset = 80;
                        final double left = media.width - menuWidth - 16;
                        final double right = 16;
                        final double top = menuTopOffset;
                        final double bottom = media.height - top - 200;
                        showMenu<void>(
                          context: context,
                          position: RelativeRect.fromLTRB(
                            left,
                            top,
                            right,
                            bottom,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          items: [
                            PopupMenuItem<void>(
                              enabled: false,
                              padding: EdgeInsets.zero,
                              child: SizedBox(
                                width: menuWidth,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      Text(
                                        'Notifications',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'No notification',
                                        style: TextStyle(color: Colors.black54),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: _showCityFilter,
                      icon: Icon(
                        Icons.location_city,
                        color: _selectedCity != null
                            ? Colors.amber
                            : Colors.white,
                      ),
                      tooltip: 'Filter by city',
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: IndexedStack(
          index: _tab,
          children: [
            _buildServicesTab(),
            BookingsScreen(
              isUrdu: lang == 'Urdu',
              onFindServices: () => setState(() => _tab = 0),
            ),
            ChatScreen(isUrdu: lang == 'Urdu'),
            const SettingsScreen(),
            ProfileScreen(isUrdu: lang == 'Urdu'),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    String label,
    IconData icon,
    bool isSelected,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark ? AppColors.cardDark : const Color(0xFFF8F9FA);

    final iconContainerColor = isDark ? Colors.white10 : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final accentColor = AppColors.accent;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CategoryProvidersScreen(
              category: label,
              selectedCity: _selectedCity,
              userPos: _userPos,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? AppColors.accent
                : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.03)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.01),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconContainerColor,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Icon(icon, color: accentColor, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TranslatedText(
                label,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isSelected
                  ? AppColors.accent
                  : (isDark ? Colors.white30 : Colors.black26),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeServiceCard(Map<String, String> service, double height) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = service['name'] ?? 'Service';
    final photoUrl = service['imageUrl'] ?? '';

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : const Color(0xFFEFF1F8),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Consumer(
                    builder: (context, ref, child) {
                      final isFav = ref.watch(favoritesProvider).favoriteServices.contains(name);
                      return GestureDetector(
                        onTap: () {
                          ref.read(favoritesProvider.notifier).toggleService(name);
                        },
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isFav ? Colors.white : AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.accent, width: 2),
                          ),
                          child: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.green : Colors.black,
                            size: 16,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                  child: photoUrl.isNotEmpty
                      ? Image.network(
                          photoUrl,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          cacheWidth: 600,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: isDark
                                    ? Colors.grey[800]
                                    : Colors.grey[300],
                                width: double.infinity,
                                height: double.infinity,
                                child: Icon(
                                  Icons.category,
                                  size: 40,
                                  color: isDark
                                      ? Colors.grey[600]
                                      : Colors.grey[400],
                                ),
                              ),
                        )
                      : Container(
                          color: isDark ? Colors.grey[800] : Colors.grey[300],
                          width: double.infinity,
                          height: double.infinity,
                          child: Icon(
                            Icons.category,
                            size: 40,
                            color: isDark ? Colors.grey[600] : Colors.grey[400],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaggeredServices(
    BuildContext context,
    List<Map<String, String>> services,
    int crossAxisCount,
  ) {
    final List<List<Widget>> columns = List.generate(crossAxisCount, (_) => []);

    for (int i = 0; i < services.length; i++) {
      final service = services[i];
      final colIndex = i % crossAxisCount;

      final isEvenCol = colIndex % 2 == 0;
      final isEvenRow = (i ~/ crossAxisCount) % 2 == 0;
      final height = (isEvenCol == isEvenRow) ? 200.0 : 240.0;

      columns[colIndex].add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CategoryProvidersScreen(
                  category: service['name'] ?? '',
                  selectedCity: _selectedCity,
                  userPos: _userPos,
                ),
              ),
            ),
            child: _buildHomeServiceCard(service, height),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(crossAxisCount, (colIndex) {
        return Expanded(child: Column(children: columns[colIndex]));
      }).expand((w) => [w, const SizedBox(width: 12)]).toList()..removeLast(),
    );
  }

  Widget _buildHeaderRow(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = AppColors.accent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TranslatedText(
            'BROWSE BY CATEGORY',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              letterSpacing: 0.6,
              color: isDark ? Colors.white70 : Colors.black87,
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() {
                _showAllCategories = !_showAllCategories;
              });
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TranslatedText(
                  _showAllCategories ? 'Show less' : 'View all',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _showAllCategories ? Icons.keyboard_arrow_up : Icons.chevron_right,
                  color: accentColor,
                  size: 16,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesTabMobile() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      color: const Color(0xFF6C63FF),
      onRefresh: _getUserLocation,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeaderRow(context)),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.8,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate((context, index) {
                final c = _categories[index];
                return _buildCategoryCard(context, c.$1, c.$2, false);
              }, childCount: _showAllCategories ? _categories.length : 6),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TranslatedText(
                    'POPULAR SERVICES',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 0.6,
                      color: isDark ? Colors.white70 : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            sliver: SliverToBoxAdapter(
              child: _buildStaggeredServices(context, _popularServices, 2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isWide = constraints.maxWidth > 600;

        if (!isWide) {
          return _buildServicesTabMobile();
        }

        Widget categoryPanel = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderRow(context),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _showAllCategories ? _categories.length : 6,
                itemBuilder: (context, index) {
                  final c = _categories[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: _buildCategoryCard(context, c.$1, c.$2, false),
                  );
                },
              ),
            ),
          ],
        );

        Widget providerList = RefreshIndicator(
          color: const Color(0xFF6C63FF),
          onRefresh: _getUserLocation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(
              top: 8,
              bottom: 100,
              left: 8,
              right: 8,
            ),
            child: _buildStaggeredServices(
              context,
              _popularServices,
              Responsive.gridColumns(context),
            ),
          ),
        );

        return Row(
          children: [
            Expanded(flex: 1, child: categoryPanel),
            Expanded(flex: 3, child: providerList),
          ],
        );
      },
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
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final c = Color.lerp(
          Colors.grey[300]!,
          Colors.grey[100]!,
          _anim.value,
        )!;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
          ),
          child: Row(
            children: [
              CircleAvatar(radius: 30, backgroundColor: c),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: 120,
                      color: c,
                      margin: const EdgeInsets.only(bottom: 8),
                    ),
                    Container(
                      height: 10,
                      width: 80,
                      color: c,
                      margin: const EdgeInsets.only(bottom: 8),
                    ),
                    Container(height: 10, width: 160, color: c),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
