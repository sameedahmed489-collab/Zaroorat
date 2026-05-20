import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../app_colors.dart';
import '../../backend/services/maps_service.dart';
import '../../backend/services/gemini_service.dart';
import '../widgets/translated_text.dart';
import '../widgets/provider_avatar.dart';
import 'booking_confirmation_screen.dart';
import '../utils/responsive.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/favorites_provider.dart';

class ProviderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> provider;
  final bool isUrdu;
  const ProviderDetailScreen({
    super.key,
    required this.provider,
    this.isUrdu = false,
  });

  @override
  State<ProviderDetailScreen> createState() => _ProviderDetailScreenState();
}

class _ProviderDetailScreenState extends State<ProviderDetailScreen> {
  String _distanceStr = "📍 Calculating distance...";
  String _durationStr = "";
  List<LatLng> _routePoints = [];
  LatLng? _userPos;

  final GeminiService _gemini = GeminiService();
  Map<String, int>? _priceBreakdown;
  bool _isBooked = false;

  @override
  void initState() {
    super.initState();
    _loadMapData();
    _calculateAiPrice();
  }

  Future<void> _loadMapData() async {
    try {
      // Step 1 — check and request permission first
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      Position? pos;

      // Step 2 — try last known position first (fastest, no timeout risk)
      pos = await Geolocator.getLastKnownPosition();

      // Step 3 — if no last known, get fresh with a timeout
      pos ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,  // low = faster, enough for distance calc
          timeLimit: Duration(seconds: 8), // hard timeout — won't hang forever
        ),
      );

      _userPos = LatLng(pos.latitude, pos.longitude);

      final double pLat = (widget.provider['lat'] ?? 0.0).toDouble();
      final double pLng = (widget.provider['lng'] ?? 0.0).toDouble();

      if (pLat != 0 && pLng != 0) {
        // Distance Matrix API
        final distResult = await MapsService.getRealDistance(
          pos.latitude, pos.longitude,
          pLat, pLng,
        );

        // Directions Route API
        final route = await MapsService.getRealRoute(
          pos.latitude, pos.longitude,
          pLat, pLng,
        );

        if (mounted) {
          setState(() {
            _distanceStr = "📍 ${distResult['distance'] ?? 'Nearby'}";
            _durationStr = " • ${distResult['duration'] ?? ''} drive";
            _routePoints = route;
          });
        }
      } else {
        // Provider has no lat/lng — show their location text instead
        if (mounted) {
          setState(() {
            _distanceStr =
                "📍 ${widget.provider['location'] ?? 'Location not set'}";
            _durationStr = "";
          });
        }
      }
    } catch (e) {
      // Location permission denied or timed out — show provider area instead
      if (mounted) {
        setState(() {
          _distanceStr =
              "📍 ${widget.provider['location'] ?? 'Location not set'}";
          _durationStr = "";
        });
      }
    }
  }

  Future<void> _calculateAiPrice() async {
    // API 6.4 - Dynamic Pricing
    final breakdown = await _gemini.calculateDynamicPrice(
      basePrice: (widget.provider['price'] ?? 1000).toInt(),
      distanceKm: 5.0, // Mock distance or calculated
      isUrgent: false,
      isPeakHour: DateTime.now().hour > 17,
    );
    if (mounted) setState(() => _priceBreakdown = breakdown);
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final double rating = (provider['rating'] ?? 0).toDouble();
    final pLat = (provider['lat'] ?? 0.0).toDouble();
    final pLng = (provider['lng'] ?? 0.0).toDouble();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBgColor = isDark ? AppColors.cardDark : Colors.white;
    final textGrey = isDark ? AppColors.textSecondaryDark : Colors.grey;
    final disabledBg = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return Scaffold(
      appBar: AppBar(
        title: TranslatedText(provider['name']?.split(' (')[0] ?? 'Provider'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final isFav = ref.watch(favoritesProvider).favoriteWorkers.contains(provider['id']);
              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.green : Colors.white,
                ),
                onPressed: () {
                  ref.read(favoritesProvider.notifier).toggleWorker(provider['id']);
                },
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16,
            MediaQuery.of(context).padding.bottom + 12),
        decoration: BoxDecoration(
          color: navBgColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Price on the left
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Price',
                    style: TextStyle(color: textGrey, fontSize: 12)),
                Text(
                  _priceBreakdown != null
                      ? 'Rs. ${_priceBreakdown!['total']}'
                      : 'Calculating...',
                  style: const TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // Book Now on the right
            Expanded(
              child: ElevatedButton(
                onPressed: _priceBreakdown == null
                    ? null
                    : () async {
                        final booked = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BookingConfirmationScreen(
                              provider: provider,
                              isUrdu: widget.isUrdu,
                              totalPrice: _priceBreakdown!['total'] ?? 1000,
                            ),
                          ),
                        );
                        if (booked == true && mounted) {
                          setState(() => _isBooked = true);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isBooked ? AppColors.accent : AppColors.primary,
                  disabledBackgroundColor: disabledBg,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _isBooked ? Icons.check_circle : Icons.calendar_month,
                      color: _isBooked ? Colors.black : Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    TranslatedText(
                      _isBooked ? 'Booking Confirmed ✓' : 'Book Now',
                      style: TextStyle(
                        color: _isBooked ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map Section
            Container(
              height: 250,
              width: double.infinity,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.black12)),
              ),
              child: pLat != 0
                  ? FlutterMap(
                      options: MapOptions(
                        initialCenter: _userPos ?? LatLng(pLat, pLng),
                        initialZoom: 12,
                        maxZoom: 19,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.zaroorat.app',
                        ),
                        if (_routePoints.isNotEmpty)
                          PolylineLayer(
                            polylines: [
                              Polyline<Object>(
                                points: _routePoints,
                                color: Colors.blue,
                                strokeWidth: 4,
                              ),
                              // Direct connection line if route is available
                              if (_userPos != null)
                                Polyline<Object>(
                                  points: [_userPos!, LatLng(pLat, pLng)],
                                  color: Colors.green.withValues(alpha: 0.5),
                                  strokeWidth: 2,
                                ),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            if (_userPos != null)
                              Marker(
                                point: _userPos!,
                                width: 40,
                                height: 40,
                                child: const Icon(
                                  Icons.my_location,
                                  color: Colors.blue,
                                  size: 30,
                                ),
                              ),
                            Marker(
                              point: LatLng(pLat, pLng),
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.red,
                                size: 40,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : const Center(
                      child: TranslatedText('Map Location Unavailable'),
                    ),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$_distanceStr$_durationStr",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: Responsive.fontSize(context, 16),
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Provider Info Header
                  Row(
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
                              provider['service'] ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: Responsive.fontSize(context, 18),
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 18,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),
                  const TranslatedText(
                    'Price Breakdown',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 10),
                  if (_priceBreakdown != null) ...[
                    _row(
                      const TranslatedText('Base Fee'),
                      'Rs. ${_priceBreakdown!['base']}',
                    ),
                    _row(
                      const TranslatedText('Distance Fee'),
                      'Rs. ${_priceBreakdown!['distance']}',
                    ),
                    _row(
                      const TranslatedText('Urgency Fee'),
                      'Rs. ${_priceBreakdown!['urgency']}',
                    ),
                    _row(
                      const TranslatedText('Peak Hour Fee'),
                      'Rs. ${_priceBreakdown!['peak']}',
                    ),
                    const Divider(),
                    _row(
                      const TranslatedText('Total'),
                      'Rs. ${_priceBreakdown!['total']}',
                      isBold: true,
                    ),
                  ] else
                    const Center(child: CircularProgressIndicator()),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(Widget l, String v, {bool isBold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        l,
        Text(
          v,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isBold ? AppColors.accent : null,
          ),
        ),
      ],
    ),
  );
}
