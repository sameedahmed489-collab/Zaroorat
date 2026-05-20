import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../app_colors.dart';
import '../services/maps_service.dart';
import '../widgets/translated_text.dart';
import '../screens/conversation_screen.dart';
import '../screens/chat_screen.dart';
import 'provider_avatar.dart';

class ProviderCard extends StatefulWidget {
  final Map<String, dynamic> provider;
  final bool isUrdu;
  final VoidCallback onTap;
  final String? rankingReason;
  final Position? userPosition;

  const ProviderCard({
    super.key,
    required this.provider,
    required this.onTap,
    this.isUrdu = false,
    this.rankingReason,
    this.userPosition,
  });

  @override
  State<ProviderCard> createState() => _ProviderCardState();
}

class _ProviderCardState extends State<ProviderCard> {
  String _distanceStr = '📍 Calculating...';
  String _durationStr = '';

  @override
  void initState() {
    super.initState();
    _getRealDistance();
  }

  LatLng? _resolveProviderPosition() {
    final dynamic lat = widget.provider['lat'];
    final dynamic lng = widget.provider['lng'];
    if (lat is num && lng is num && lat != 0 && lng != 0) {
      return LatLng(lat.toDouble(), lng.toDouble());
    }

    final dynamic liveLocation = widget.provider['live_location'];
    if (liveLocation is GeoPoint) {
      return LatLng(liveLocation.latitude, liveLocation.longitude);
    }

    if (liveLocation is Map) {
      final dynamic liveLat = liveLocation['latitude'] ?? liveLocation['lat'];
      final dynamic liveLng = liveLocation['longitude'] ?? liveLocation['lng'];
      if (liveLat is num && liveLng is num && liveLat != 0 && liveLng != 0) {
        return LatLng(liveLat.toDouble(), liveLng.toDouble());
      }
    }

    return null;
  }

  String _providerLocationLabel() {
    final location = widget.provider['location'];
    if (location is String && location.trim().isNotEmpty) {
      return location.trim();
    }

    final serviceArea = widget.provider['service_area'];
    if (serviceArea is Map && serviceArea['label'] is String) {
      final label = serviceArea['label'].toString().trim();
      if (label.isNotEmpty) return label;
    }

    return '';
  }

  Future<void> _getRealDistance() async {
    try {
      final providerPos = _resolveProviderPosition();
      Position? pos = widget.userPosition;

      if (pos == null) {
        pos = await Geolocator.getLastKnownPosition();
        if (pos == null) {
          try {
            pos = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.low,
                timeLimit: Duration(seconds: 5),
              ),
            );
          } catch (_) {
            pos = null;
          }
        }
      }

      if (providerPos == null) {
        if (!mounted) return;
        final fallback = _providerLocationLabel();
        setState(() {
          _distanceStr = fallback.isNotEmpty ? '📍 $fallback' : '📍 Location unavailable';
        });
        return;
      }

      if (pos == null) {
        if (!mounted) return;
        final fallback = _providerLocationLabel();
        setState(() {
          _distanceStr = fallback.isNotEmpty ? '📍 $fallback' : '📍 Location unavailable';
        });
        return;
      }

      final Distance distance = Distance();
      final double km = distance.as(
        LengthUnit.Meter,
        LatLng(pos.latitude, pos.longitude),
        providerPos,
      ) / 1000.0;

      if (!mounted) return;
      setState(() {
        _distanceStr = '📍 ${km.toStringAsFixed(1)} km';
      });

      final result = await MapsService.getRealDistance(
        pos.latitude,
        pos.longitude,
        providerPos.latitude,
        providerPos.longitude,
      );

      if (mounted && result['duration'] != null && result['duration'] != 'Calculating...') {
        setState(() {
          _durationStr = ' • ${result['duration']} drive';
        });
      }
    } catch (_) {
      if (!mounted) return;
      final fallback = _providerLocationLabel();
      setState(() {
        _distanceStr = fallback.isNotEmpty ? '📍 $fallback' : '📍 Location unavailable';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool available = widget.provider['available'] == true;
    final double rating = (widget.provider['rating'] ?? 0).toDouble();
    final int price = (widget.provider['price'] ?? 0).toInt();
    final String cleanName = (widget.provider['name'] ?? '').split(' (')[0];

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: AppColors.cardShadow, blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProviderAvatar(
                    name: cleanName,
                    photoUrl: widget.provider['photoUrl'],
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TranslatedText(
                                cleanName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: available
                                    ? AppColors.success.withValues(alpha: 0.12)
                                    : AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: available ? AppColors.success : AppColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  TranslatedText(
                                    available ? 'Available' : 'Busy',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: available ? AppColors.success : AppColors.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                          ),
                          child: TranslatedText(
                            widget.provider['service'] ?? 'Professional',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$_distanceStr$_durationStr',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFFFC107), size: 16),
                            const SizedBox(width: 3),
                            Text(
                              rating.toStringAsFixed(1),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.provider['location'] ?? '',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Rs. $price',
                                style: const TextStyle(
                                  color: AppColors.textOnDark,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _buildIconButton(
                        Icons.call,
                        Colors.blue,
                        onTap: () async {
                          final phone = widget.provider['phone']?.toString() ?? '+92 300 0000000';
                          final cleanPhone = phone.replaceAll(' ', '');
                          await showDialog(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Contact Provider'),
                              content: Text('How to contact $cleanPhone?'),
                              actions: [
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    final uri = Uri.parse('https://wa.me/$cleanPhone');
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                                    }
                                  },
                                  child: const Text('WhatsApp'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    final uri = Uri.parse('tel:$cleanPhone');
                                    if (await canLaunchUrl(uri)) {
                                      await launchUrl(uri);
                                    }
                                  },
                                  child: const Text('Phone Call'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      _buildIconButton(
                        Icons.message_rounded,
                        Colors.green,
                        onTap: () {
                          ChatScreen.addConversation({
                            'provider': widget.provider['name'],
                            'lastMessage': 'Tap to start chatting',
                            'time': 'Now',
                            'messages': [],
                            'photoUrl': widget.provider['photoUrl'],
                          });
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => ConversationScreen(
                              providerName: widget.provider['name'] ?? 'Provider',
                              messages: [],
                              photoUrl: widget.provider['photoUrl']?.toString(),
                            ),
                          ));
                        },
                      ),
                    ],
                  ),
                  ElevatedButton(
                    onPressed: widget.onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const TranslatedText('Hire Now', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              if (widget.rankingReason != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Text(
                    '🤖 AI: ${widget.rankingReason!}',
                    style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIconButton(IconData icon, Color color, {VoidCallback? onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, color: color, size: 20),
        onPressed: onTap,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
