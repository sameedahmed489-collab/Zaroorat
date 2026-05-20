import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';
import '../../backend/services/maps_service.dart';
import 'package:go_router/go_router.dart';
import 'bookings_screen.dart';

class TrackingScreen extends StatefulWidget {
  final String providerName;
  final double providerLat;
  final double providerLng;
  final double userLat;
  final double userLng;
  final String service;
  final String estimatedTime;
  final String? bookingId;
  final String? firestoreDocId;

  const TrackingScreen({
    super.key,
    required this.providerName,
    required this.providerLat,
    required this.providerLng,
    required this.userLat,
    required this.userLng,
    required this.service,
    required this.estimatedTime,
    this.bookingId,
    this.firestoreDocId,
  });

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  
  String _currentStatus = 'Confirmed';
  int _etaMinutes = 15;
  Timer? _timer;
  List<LatLng> _routePoints = [];
  
  final List<String> _statusSteps = [
    'Confirmed',
    'On the Way',
    'Almost There',
    'Arrived',
    'Service Started',
    'Completed',
  ];
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _startTracking();
    _loadRoute();
  }

  Future<void> _loadRoute() async {
    final route = await MapsService.getRealRoute(
      widget.userLat,
      widget.userLng,
      widget.providerLat,
      widget.providerLng,
    );
    if (mounted) setState(() => _routePoints = route);
  }

  void _startTracking() {
    _timer = Timer.periodic(
      const Duration(seconds: 10),
      (timer) {
        if (_currentStep < _statusSteps.length - 1) {
          setState(() {
            _currentStep++;
            _currentStatus = _statusSteps[_currentStep];
            if (_etaMinutes > 0) {
              _etaMinutes -= 2;
            }
          });
        } else {
          timer.cancel();
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const TranslatedText('Tracking Provider'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Map
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(
                  widget.userLat,
                  widget.userLng,
                ),
                initialZoom: 13,
                maxZoom: 19,
              ),
              children: [
                TileLayer(
                  urlTemplate:
                    'https://a.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.zaroorat.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(
                        widget.userLat,
                        widget.userLng,
                      ),
                      width: 80,
                      height: 80,
                      child: Column(
                        children: [
                          const Icon(
                            Icons.person_pin_circle,
                            color: Colors.blue,
                            size: 40,
                          ),
                          TranslatedText(
                            'You',
                            style: TextStyle(
                              fontSize: Responsive.fontSize(context, 10),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Marker(
                      point: LatLng(
                        widget.providerLat,
                        widget.providerLng,
                      ),
                      width: 80,
                      height: 80,
                      child: Column(
                        children: [
                          const Icon(
                            Icons.engineering,
                            color: Colors.green,
                            size: 40,
                          ),
                          TranslatedText(
                            widget.providerName.split(' ')[0],
                            style: TextStyle(
                              fontSize: Responsive.fontSize(context, 10),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints.isNotEmpty
                          ? _routePoints
                          : [
                              LatLng(widget.userLat, widget.userLng),
                              LatLng(widget.providerLat, widget.providerLng),
                            ],
                      strokeWidth: 3,
                      color: Colors.green,
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Status panel
          Container(
            height: 260,
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            color: Colors.white,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Provider info
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.green,
                        child: Icon(
                          Icons.engineering,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TranslatedText(
                            widget.providerName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: Responsive.fontSize(context, 16),
                            ),
                          ),
                          TranslatedText(
                            widget.service,
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Column(
                        children: [
                          Text(
                            '$_etaMinutes mins',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: Responsive.fontSize(context, 20),
                              color: Colors.green,
                            ),
                          ),
                          TranslatedText(
                            'ETA',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: Responsive.fontSize(context, 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Status steps
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: _statusSteps.asMap().entries.map((entry) {
                        bool isCompleted = entry.key <= _currentStep;
                        bool isCurrent = entry.key == _currentStep;
                        return Column(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                color: isCompleted
                                  ? Colors.green
                                  : Colors.grey[300],
                                shape: BoxShape.circle,
                                border: isCurrent
                                  ? Border.all(
                                    color: Colors.green,
                                    width: 2,
                                  )
                                  : null,
                              ),
                              child: Icon(
                                isCompleted
                                  ? Icons.check
                                  : Icons.circle,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TranslatedText(
                              entry.value.split(' ')[0],
                              style: TextStyle(
                                fontSize: Responsive.fontSize(context, 8),
                                color: isCompleted
                                  ? Colors.green
                                  : Colors.grey,
                                fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Current status
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.green.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        TranslatedText(
                          _currentStatus,
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Cancel Request button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const TranslatedText('Cancel Request'),
                            content: const TranslatedText(
                              'Are you sure you want to cancel this service request?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext, false),
                                child: const TranslatedText('No'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(dialogContext, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: const TranslatedText('Yes, Cancel'),
                              ),
                            ],
                          ),
                        ).then((shouldCancel) async {
                          if (shouldCancel == true && context.mounted) {
                            final docId = widget.firestoreDocId;
                            final bId = widget.bookingId;
                            
                            if (docId != null && docId.isNotEmpty) {
                              try {
                                await FirebaseFirestore.instance
                                    .collection('bookings')
                                    .doc(docId)
                                    .update({'status': 'cancelled'});
                              } catch (e) {
                                if (bId != null && bId.isNotEmpty) {
                                  BookingsScreen.cancelledDemoBookingIds.add(bId);
                                }
                              }
                            } else if (bId != null && bId.isNotEmpty) {
                              BookingsScreen.cancelledDemoBookingIds.add(bId);
                            }

                            if (context.mounted) {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                try {
                                  context.pop();
                                } catch (_) {
                                  context.go('/');
                                }
                              }
                            }
                          }
                        });
                      },
                      icon: const Icon(Icons.cancel_outlined, color: Colors.red, size: 18),
                      label: const TranslatedText(
                        'Cancel Request',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
