import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../database/firebase_service.dart';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';
import '../widgets/provider_avatar.dart';
import 'tracking_screen.dart';
import 'provider_detail_screen.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  final bool isUrdu;
  final VoidCallback onFindServices;
  static final Set<String> cancelledDemoBookingIds = {};
  // Sequential counter for new booking IDs (starts after the 4 demo bookings)
  static int _newBookingCounter = 0;
  static String nextBookingId() {
    _newBookingCounter++;
    return 'ZR-2024-${(4 + _newBookingCounter).toString().padLeft(3, '0')}';
  }
  const BookingsScreen({
    super.key,
    this.isUrdu = false,
    required this.onFindServices,
  });

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  String _selectedDate = 'All';

  bool _isSelectionMode = false;
  final Set<String> _selectedBookingIds = {};
  final Set<String> _deletedDemoBookingIds = {};

  static const _demoBookings = [
    {
      'providerName': "Ali AC Repair",
      'service': "AC Repair",
      'status': "confirmed",
      'date': "Today",
      'time': "10:00 AM",
      'price': 1700,
      'bookingId': "ZR-2024-001",
      'photoUrl': "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400",
    },
    {
      'providerName': "Hassan Plumber",
      'service': "Plumbing",
      'status': "confirmed",
      'date': "Tomorrow",
      'time': "2:00 PM",
      'price': 800,
      'bookingId': "ZR-2024-002",
      'photoUrl': "https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400",
    },
    {
      'providerName': "Ahmed Electric",
      'service': "Electrician",
      'status': "confirmed",
      'date': "Monday",
      'time': "11:00 AM",
      'price': 1200,
      'bookingId': "ZR-2024-003",
      'photoUrl': "https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=400",
    },
    {
      'providerName': "Sara Beauty",
      'service': "Beautician",
      'status': "completed",
      'date': "Yesterday",
      'time': "4:00 PM",
      'price': 2500,
      'bookingId': "ZR-2024-004",
      'photoUrl': "https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400",
    },
  ];

  Future<void> _deleteSelectedBookings(List<Map<String, dynamic>> visibleBookings) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const TranslatedText('Delete Bookings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TranslatedText(
          'Are you sure you want to delete ${_selectedBookingIds.length} cancelled booking(s)?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const TranslatedText('No', style: TextStyle(color: AppColors.accent)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const TranslatedText('Yes Delete'),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    final toDeleteIds = List<String>.from(_selectedBookingIds);

    // Identify which are demo bookings vs Firestore bookings
    final demoIdsToDelete = <String>[];
    final firestoreIdsToDelete = <String>[];

    for (final id in toDeleteIds) {
      final match = visibleBookings.firstWhere((b) => b['bookingId']?.toString() == id);
      final docId = match['id']?.toString();
      if (docId == null || docId.isEmpty) {
        demoIdsToDelete.add(id);
      } else {
        firestoreIdsToDelete.add(docId);
      }
    }

    setState(() {
      _deletedDemoBookingIds.addAll(demoIdsToDelete);
      _selectedBookingIds.removeAll(toDeleteIds);
      if (_selectedBookingIds.isEmpty) {
        _isSelectionMode = false;
      }
    });

    if (firestoreIdsToDelete.isNotEmpty) {
      try {
        await FirebaseService.deleteBookings(firestoreIdsToDelete);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Selected bookings deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting bookings: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected bookings deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _deleteSingleBooking(Map<String, dynamic> booking, List<Map<String, dynamic>> visibleBookings) async {
    final bookingId = booking['bookingId']?.toString() ?? '';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const TranslatedText('Delete Booking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const TranslatedText(
          'Are you sure you want to delete this cancelled booking?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const TranslatedText('No', style: TextStyle(color: AppColors.accent)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const TranslatedText('Yes Delete'),
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    final docId = booking['id']?.toString();
    if (docId == null || docId.isEmpty) {
      setState(() {
        _deletedDemoBookingIds.add(bookingId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      try {
        await FirebaseService.deleteBookings([docId]);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting booking: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _cancelBooking(Map<String, dynamic> booking) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const TranslatedText(
          'Cancel Booking',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const TranslatedText(
          'Are you sure you want to cancel this booking?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const TranslatedText(
              'No',
              style: TextStyle(color: AppColors.accent),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            child: const TranslatedText('Yes, Cancel'),
          ),
        ],
      ),
    ) ??
        false;

    if (!confirm) return;

    final docId = booking['id']?.toString();
    final bookingId = booking['bookingId']?.toString() ?? '';

    if (docId == null || docId.isEmpty) {
      // Demo booking — mark cancelled in memory and rebuild
      setState(() {
        BookingsScreen.cancelledDemoBookingIds.add(bookingId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking cancelled'),
            backgroundColor: Colors.redAccent,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      // Real Firestore booking — update status
      try {
        await FirebaseService.updateBookingStatus(docId, 'cancelled');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking cancelled'),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error cancelling: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.read(currentUserProvider);
    final userId = user?.uid ?? 'local_guest';

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: FirebaseService.streamUserBookings(userId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF131313),
            body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
          );
        }

        final realBookings = snap.data ?? [];
        // Always show demo bookings + any real Firestore bookings together
        final demoAsMaps = _demoBookings
            .map((b) => Map<String, dynamic>.from(b))
            .toList();
        final rawBookings = [...realBookings, ...demoAsMaps];
        final allBookings = rawBookings.map((b) {
          final bId = b['id']?.toString() ?? b['bookingId']?.toString() ?? '';
          if (BookingsScreen.cancelledDemoBookingIds.contains(bId)) {
            final copy = Map<String, dynamic>.from(b);
            copy['status'] = 'cancelled';
            return copy;
          }
          return b;
        }).toList();

        // Filter out deleted demo bookings
        final visibleBookings = allBookings.where((b) {
          final id = b['bookingId']?.toString() ?? '';
          return !_deletedDemoBookingIds.contains(id);
        }).toList();

        // Extract unique dates
        final Set<String> uniqueDates = {'All'};
        for (var b in visibleBookings) {
          final date = b['date']?.toString() ?? 'Unknown';
          uniqueDates.add(date);
        }
        final dateList = uniqueDates.toList();
        dateList.sort((a, b) {
          if (a == 'All') return -1;
          if (b == 'All') return 1;
          return a.compareTo(b);
        });

        // Filter bookings by selected date
        final filteredBookings = _selectedDate == 'All' 
            ? visibleBookings 
            : visibleBookings.where((b) => b['date'] == _selectedDate).toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: const TranslatedText(
              'My Bookings',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
            ),
            actions: [
              if (_isSelectionMode) ...[
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: _selectedBookingIds.isEmpty
                        ? Colors.white24
                        : Colors.redAccent,
                  ),
                  onPressed: _selectedBookingIds.isEmpty
                      ? null
                      : () => _deleteSelectedBookings(visibleBookings),
                  tooltip: 'Delete Selected',
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _isSelectionMode = false;
                      _selectedBookingIds.clear();
                    });
                  },
                  child: const TranslatedText(
                    'Cancel',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                  ),
                ),
              ] else ...[
                TextButton.icon(
                  icon: const Icon(Icons.check_box_outlined, size: 18, color: AppColors.accent),
                  label: const TranslatedText(
                    'Select',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    setState(() {
                      _isSelectionMode = true;
                    });
                  },
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              // Date Filter Bar
              Container(
                height: 60,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: dateList.length,
                  itemBuilder: (context, index) {
                    final date = dateList[index];
                    final isSelected = _selectedDate == date;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDate = date),
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.accent : Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: isSelected ? AppColors.accent : AppColors.divider),
                        ),
                        child: TranslatedText(
                          date,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: Responsive.fontSize(context, 12),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: filteredBookings.isEmpty
                    ? Center(child: TranslatedText('No bookings on this date'))
                    : ListView.separated(
                        padding: const EdgeInsets.only(
                          bottom: 100, // Space for bottom nav
                          top: 16,
                          left: 16,
                          right: 16,
                        ),
                        itemCount: filteredBookings.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final booking = filteredBookings[i];
                          final status = (booking['status'] ?? 'confirmed').toString().toLowerCase();
                          final bookingId = booking['bookingId']?.toString() ?? '';
                          final isCancelled = status == 'cancelled';
                          final isSelected = _selectedBookingIds.contains(bookingId);

                          return Row(
                            children: [
                              if (_isSelectionMode) ...[
                                if (isCancelled) ...[
                                  Checkbox(
                                    activeColor: AppColors.accent,
                                    checkColor: Colors.black,
                                    value: isSelected,
                                    side: const BorderSide(color: Colors.white30, width: 1.5),
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedBookingIds.add(bookingId);
                                        } else {
                                          _selectedBookingIds.remove(bookingId);
                                        }
                                      });
                                    },
                                  ),
                                ] else ...[
                                  const SizedBox(width: 48), // Align non-cancelled cards
                                ],
                              ],
                              Expanded(
                                child: GestureDetector(
                                  onTap: _isSelectionMode && isCancelled
                                      ? () {
                                          setState(() {
                                            if (isSelected) {
                                              _selectedBookingIds.remove(bookingId);
                                            } else {
                                              _selectedBookingIds.add(bookingId);
                                            }
                                          });
                                        }
                                      : null,
                                  child: _BookingCard(
                                    booking: booking,
                                    isUrdu: widget.isUrdu,
                                    onDelete: () => _deleteSingleBooking(booking, visibleBookings),
                                    onCancel: () => _cancelBooking(booking),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BookingCard extends StatefulWidget {
  final Map<String, dynamic> booking;
  final bool isUrdu;
  final VoidCallback? onDelete;
  final VoidCallback? onCancel;
  const _BookingCard({
    required this.booking,
    required this.isUrdu,
    this.onDelete,
    this.onCancel,
  });

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  bool _hasRated = false;
  int _submittedRating = 0;

  @override
  void initState() {
    super.initState();
    // Check if already rated
    final existingRating = widget.booking['userRating'];
    if (existingRating != null && existingRating > 0) {
      _hasRated = true;
      _submittedRating = (existingRating as num).toInt();
    }
  }

  void _showRatingSheet(BuildContext context) {
    int tempRating = _submittedRating;
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ProviderAvatar(
                name: widget.booking['providerName'] ?? '',
                photoUrl: widget.booking['photoUrl'],
                radius: 36,
              ),
              const SizedBox(height: 12),
              TranslatedText(
                widget.booking['providerName'] ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              TranslatedText(
                widget.booking['service'] ?? '',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              const TranslatedText(
                'How was your experience?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              // Star rating row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return GestureDetector(
                    onTap: () => setSheetState(() => tempRating = star),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          star <= tempRating ? Icons.star : Icons.star_border,
                          key: ValueKey('$star-${star <= tempRating}'),
                          color: Colors.amber,
                          size: 40,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              // Rating label
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  tempRating == 0
                      ? 'Tap a star to rate'
                      : tempRating == 1
                          ? 'Poor'
                          : tempRating == 2
                              ? 'Fair'
                              : tempRating == 3
                                  ? 'Good'
                                  : tempRating == 4
                                      ? 'Very Good'
                                      : 'Excellent!',
                  key: ValueKey(tempRating),
                  style: TextStyle(
                    color: tempRating == 0
                        ? Colors.grey
                        : tempRating >= 4
                            ? Colors.green
                            : Colors.orange,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: tempRating == 0
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          // Save rating to Firestore if real booking
                          final bookingId = widget.booking['id']?.toString() ??
                              widget.booking['bookingId']?.toString() ?? '';
                          final providerId = widget.booking['providerId']?.toString();
                          if (!bookingId.startsWith('ZR-')) {
                            try {
                              await FirebaseService.rateBooking(
                                bookingId: bookingId,
                                providerId: providerId,
                                rating: tempRating,
                              );
                            } catch (_) {}
                          }
                          if (mounted) {
                            setState(() {
                              _hasRated = true;
                              _submittedRating = tempRating;
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(Icons.star, color: Colors.amber, size: 18),
                                    const SizedBox(width: 8),
                                    Text('Thanks! You rated ${tempRating} star${tempRating > 1 ? "s" : ""}'),
                                  ],
                                ),
                                backgroundColor: Colors.green.shade700,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                duration: const Duration(seconds: 3),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    disabledBackgroundColor: Colors.grey.shade300,
                  ),
                  child: const TranslatedText(
                    'Submit Rating',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = (widget.booking['status'] ?? 'confirmed').toString().toLowerCase();
    final ts = widget.booking['createdAt'];
    String dateStr = widget.booking['date'] ?? '';
    if (ts is Timestamp) {
      final d = ts.toDate();
      dateStr = '${d.day}/${d.month}/${d.year}';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProviderAvatar(
                name: widget.booking['providerName'] ?? '',
                photoUrl: widget.booking['photoUrl'],
                radius: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TranslatedText(
                  (widget.booking['providerName'] ?? '').split(' (')[0],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: status == 'confirmed'
                    ? Colors.green.shade100
                    : status == 'completed'
                      ? Colors.blue.shade100
                      : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: TranslatedText(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: status == 'confirmed'
                      ? Colors.green
                      : status == 'completed'
                        ? Colors.blue
                        : Colors.red,
                    fontSize: Responsive.fontSize(context, 10),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.calendar_today, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        const TranslatedText(
                          'Date: ',
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                        Flexible(
                          child: TranslatedText(
                            dateStr,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        const TranslatedText(
                          'Time: ',
                          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                        ),
                        Flexible(
                          child: TranslatedText(
                            widget.booking['time'] ?? '',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Rs. ${widget.booking['price'] ?? 0}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: Responsive.fontSize(context, 16),
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          // Show submitted stars if already rated
          if (_hasRated) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                ...List.generate(5, (i) => Icon(
                  i < _submittedRating ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 16,
                )),
                const SizedBox(width: 6),
                Text(
                  'Your rating',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: _buildActionButton(context, status),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, String status) {
    if (status == 'confirmed') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.onCancel != null) ...[
            OutlinedButton.icon(
              onPressed: widget.onCancel,
              icon: const Icon(Icons.cancel_outlined, size: 14),
              label: const TranslatedText('Cancel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
            ),
            const SizedBox(width: 8),
          ],
          ElevatedButton.icon(
            icon: const Icon(Icons.location_on, size: 16),
            label: TranslatedText(
              'Track',
              style: TextStyle(fontSize: Responsive.fontSize(context, 12)),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TrackingScreen(
                    providerName: widget.booking['providerName'] ?? 'Provider',
                    providerLat: 24.9189,
                    providerLng: 67.0294,
                    userLat: 24.8607,
                    userLng: 67.0011,
                    service: widget.booking['service'] ?? 'Service',
                    estimatedTime: '15 mins',
                    bookingId: widget.booking['bookingId']?.toString() ?? widget.booking['id']?.toString(),
                    firestoreDocId: widget.booking['id']?.toString(),
                  ),
                ),
              );
            },
          ),
        ],
      );
    } else if (status == 'completed') {
      if (_hasRated) {
        return OutlinedButton.icon(
          onPressed: () => _showRatingSheet(context),
          icon: Icon(Icons.star, size: 14, color: Colors.amber.shade600),
          label: TranslatedText('Rated $_submittedRating★'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.amber.shade700,
            side: BorderSide(color: Colors.amber.shade400),
          ),
        );
      }
      return ElevatedButton.icon(
        onPressed: () => _showRatingSheet(context),
        icon: const Icon(Icons.star_outline, size: 14),
        label: const TranslatedText('Rate Now'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      );
    } else if (status == 'legacy_completed') {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.star, size: 14, color: Colors.amber),
        label: const TranslatedText('Rated'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.accent,
          side: const BorderSide(color: AppColors.accent),
        ),
      );
    } else if (status == 'cancelled') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton.icon(
            onPressed: () async {
              try {
                final service = widget.booking['service'] ?? '';
                final list = await FirebaseService.searchProviders(service);
                final name = widget.booking['providerName'] ?? '';
                final matchedProviders = list.where((p) => 
                  p['name'] == name || (widget.booking['providerId'] != null && p['id'] == widget.booking['providerId'])
                ).toList();

                if (!context.mounted) return;
                if (matchedProviders.isNotEmpty) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProviderDetailScreen(
                        provider: matchedProviders.first,
                        isUrdu: widget.isUrdu,
                      ),
                    ),
                  );
                } else {
                  final fallbackProvider = {
                    'id': widget.booking['providerId'] ?? 'ZR-FALLBACK',
                    'name': widget.booking['providerName'],
                    'service': widget.booking['service'],
                    'price': widget.booking['price'],
                    'location': widget.booking['providerLocation'] ?? widget.booking['location'] ?? 'Karachi',
                    'photoUrl': widget.booking['photoUrl'],
                    'rating': 4.8,
                    'experience': 5,
                    'lat': 24.8607,
                    'lng': 67.0011,
                  };
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProviderDetailScreen(
                        provider: fallbackProvider,
                        isUrdu: widget.isUrdu,
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            icon: const Icon(Icons.refresh, size: 14),
            label: const TranslatedText('Rebook'),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          ),
          if (widget.onDelete != null) ...[
            const SizedBox(width: 8),
            TextButton.icon(
              icon: const Icon(
                Icons.delete_forever,
                color: Colors.redAccent,
                size: 16,
              ),
              label: const TranslatedText(
                'Delete',
                style: TextStyle(color: Colors.redAccent),
              ),
              onPressed: widget.onDelete,
            ),
          ],
        ],
      );
    }
    return const SizedBox();
  }
}

