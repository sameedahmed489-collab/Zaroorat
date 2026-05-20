import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../app_colors.dart';
import '../../database/firebase_service.dart';
import '../widgets/provider_avatar.dart';
import 'tracking_screen.dart';
import '../widgets/translated_text.dart';
import '../utils/responsive.dart';

class BookingConfirmationScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> provider;
  final bool isUrdu;
  final int totalPrice;

  const BookingConfirmationScreen({
    super.key,
    required this.provider,
    this.isUrdu = false,
    required this.totalPrice,
  });

  @override
  ConsumerState<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends ConsumerState<BookingConfirmationScreen> {
  String _selectedDate = 'Today';
  String _selectedTime = 'Morning (9AM–12PM)';
  bool _isLoading = false;
  bool _isBooked = false;
  String _bookingId = '';
  String _firestoreDocId = '';
  DateTime? _selectedDay;
  DateTime _focusedDay = DateTime.now();

  // Busy days from provider's booked slots
  late final List<DateTime> _busyDays;
  late final List<DateTime> _partialDays; // days with only some slots taken

  final _times = ['Morning (9AM–12PM)', 'Afternoon (12PM–5PM)', 'Evening (5PM–9PM)'];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _selectedDate = _formatDate(_selectedDay!);
    _loadBusyDays();
  }

  void _loadBusyDays() {
    // Parse bookedSlots from provider data
    // Format expected: ['2024-12-25', '2024-12-26'] or ['Today 3:00 PM', 'Tomorrow 5:00 PM']
    final now = DateTime.now();
    final bookedSlots = widget.provider['bookedSlots'];
    final List<DateTime> busy = [];
    final List<DateTime> partial = [];

    if (bookedSlots is List) {
      for (final slot in bookedSlots) {
        final s = slot.toString().toLowerCase();
        if (s.contains('today')) {
          busy.add(DateTime(now.year, now.month, now.day));
        } else if (s.contains('tomorrow')) {
          final t = now.add(const Duration(days: 1));
          partial.add(DateTime(t.year, t.month, t.day));
        } else {
          // Try parsing 'YYYY-MM-DD' format
          try {
            final d = DateTime.parse(s.split(' ').first);
            busy.add(DateTime(d.year, d.month, d.day));
          } catch (_) {}
        }
      }
    }

    // Add some realistic mock busy days for demo
    // (days 3 and 7 from now are fully booked)
    busy.add(DateTime(now.year, now.month, now.day + 3));
    busy.add(DateTime(now.year, now.month, now.day + 7));
    // Days 5 and 10 are partially booked
    partial.add(DateTime(now.year, now.month, now.day + 5));
    partial.add(DateTime(now.year, now.month, now.day + 10));

    setState(() {
      _busyDays = busy;
      _partialDays = partial;
    });
  }

  bool _isBusy(DateTime day) =>
      _busyDays.any((d) => isSameDay(d, day));

  bool _isPartial(DateTime day) =>
      _partialDays.any((d) => isSameDay(d, day));

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, "0")}-${date.month.toString().padLeft(2, "0")}-${date.year}';
  }

  Future<void> _confirmBooking() async {
    setState(() => _isLoading = true);
    try {
      final user = ref.read(currentUserProvider);
      final userId = user?.uid ?? 'local_guest';

      final count = await FirebaseService.userBookingCount(userId);
      final seqBookingId = 'ZR-2024-${(4 + count + 1).toString().padLeft(3, '0')}';

      final id = await FirebaseService.addBooking({
        'userId': userId,
        'providerId': widget.provider['id'],
        'providerName': widget.provider['name'],
        'service': widget.provider['service'],
        'price': widget.totalPrice,
        'status': 'confirmed',
        'date': _selectedDate,
        'time': _selectedTime,
        'providerLocation': widget.provider['location'],
        'photoUrl': widget.provider['photoUrl'],
        'bookingId': seqBookingId,
      });
      setState(() {
        _isBooked = true;
        _firestoreDocId = id;
        _bookingId = seqBookingId;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBg = isDark ? AppColors.cardDark : Colors.white;
    final textStyleColor = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.3 : 0.08);
    final disabledBg = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          // Return true to ProviderDetailScreen so it knows booking happened
          Navigator.of(context).pop(_isBooked);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const TranslatedText(
            'Book Service',
            style: TextStyle(color: Colors.white),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        bottomNavigationBar: _isBooked
            ? null // hide when success screen is showing
            : Container(
                padding: EdgeInsets.fromLTRB(
                    16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
                decoration: BoxDecoration(
                  color: navBg,
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 12,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Summary row above button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 14, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text(
                              _selectedDate,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textStyleColor),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.access_time,
                                size: 14, color: AppColors.accent),
                            const SizedBox(width: 4),
                            Text(
                              _selectedTime,
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: textStyleColor),
                            ),
                          ],
                        ),
                        Text(
                          'Rs. ${widget.totalPrice}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Confirm button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _confirmBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          disabledBackgroundColor: disabledBg,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : const TranslatedText(
                                'Confirm Booking',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
        body: _isBooked ? _buildSuccess() : _buildBookingForm(),
      ),
    );
  }

  Widget _buildBookingForm() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Provider summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            ProviderAvatar(
              name: widget.provider['name'] ?? '',
              photoUrl: widget.provider['photoUrl'],
              radius: 25,
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TranslatedText(widget.provider['name'] ?? '',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 16))),
              TranslatedText(widget.provider['service'] ?? '',
                  style: TextStyle(color: const Color(0xFFBDBDBD), fontSize: Responsive.fontSize(context, 13))),
            ])),
            Text('Rs. ${widget.totalPrice}',
                style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 18))),
          ]),
        ),
        const SizedBox(height: 24),

        // Date picker
        const TranslatedText('Select Date',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 10),
        
        // Legend above calendar
        Row(
          children: [
            const _LegendDot(color: AppColors.accent, label: 'Selected'),
            const SizedBox(width: 12),
            _LegendDot(color: Colors.red.shade400, label: 'Fully Booked'),
            const SizedBox(width: 12),
            _LegendDot(color: Colors.orange.shade400, label: 'Partially Busy'),
          ],
        ),
        const SizedBox(height: 10),

        TableCalendar(
          firstDay: DateTime.now(),
          lastDay: DateTime.now().add(const Duration(days: 60)),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
          availableGestures: AvailableGestures.horizontalSwipe,
          
          // Disable fully booked days — user cannot tap them
          enabledDayPredicate: (day) => !_isBusy(day),

          onDaySelected: (selectedDay, focusedDay) {
            if (_isBusy(selectedDay)) return;
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
              _selectedDate = _formatDate(selectedDay);
            });
          },
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary, 
              fontWeight: FontWeight.bold,
            ),
            weekendStyle: TextStyle(
              color: isDark ? AppColors.accent : AppColors.primary, 
              fontWeight: FontWeight.bold,
            ),
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
            leftChevronIcon: const Icon(Icons.chevron_left, color: AppColors.accent),
            rightChevronIcon: const Icon(Icons.chevron_right, color: AppColors.accent),
          ),
          calendarStyle: CalendarStyle(
            defaultTextStyle: const TextStyle(
              color: Color(0xFF1A1A1A), // near-black, visible in both light and dark
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            weekendTextStyle: const TextStyle(
              color: Color(0xFF444444), // slightly lighter but still clearly visible
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            selectedDecoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            selectedTextStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            todayDecoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            todayTextStyle: const TextStyle(color: AppColors.primary),
            disabledDecoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.red.shade300, width: 1.5),
            ),
            disabledTextStyle: TextStyle(
              color: Colors.red.shade400,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.lineThrough,
            ),
            outsideDaysVisible: false,
          ),
          
          // Custom builders for partial days (orange border)
          calendarBuilders: CalendarBuilders(
            defaultBuilder: (context, day, focusedDay) {
              if (_isPartial(day)) {
                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.orange.withValues(alpha: 0.15) : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isDark ? Colors.orange.shade700 : Colors.orange.shade400,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        color: isDark ? Colors.orange.shade300 : Colors.orange.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }
              return null;
            },
          ),
        ),
        const SizedBox(height: 24),

        // Time slot picker
        const TranslatedText('Select Time Slot',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 10),
        Column(children: _times.map((t) => GestureDetector(
          onTap: () => setState(() => _selectedTime = t),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: _selectedTime == t ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _selectedTime == t ? AppColors.primary : AppColors.divider,
              ),
            ),
            child: Row(children: [
              Icon(
                t.contains('Morning') ? Icons.wb_sunny :
                t.contains('Afternoon') ? Icons.wb_cloudy : Icons.nightlight,
                color: _selectedTime == t ? AppColors.accent : AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 12),
              TranslatedText(t, style: TextStyle(
                color: _selectedTime == t ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: Responsive.fontSize(context, 14),
              )),
                  const Spacer(),
              if (_selectedTime == t)
                const Icon(Icons.check_circle, color: AppColors.accent, size: 20),
            ]),
          ),
        )).toList()),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _buildSuccess() {
    return Stack(
      children: [
        // ── Main content ──────────────────────────────────
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(32, 80, 32, 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Green checkmark
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: AppColors.accent,
                    size: 70,
                  ),
                ),
                const SizedBox(height: 24),
                const TranslatedText(
                  'Booking Confirmed!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 26,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const TranslatedText(
                  'Your service has been booked successfully.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),

                // Receipt card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(children: [
                    _ConfirmRow(Icons.tag, 'Confirmation #', _bookingId),
                    const Divider(height: 20),
                    _ConfirmRow(Icons.person, 'Provider',
                        widget.provider['name'] ?? ''),
                    const SizedBox(height: 8),
                    _ConfirmRow(Icons.build, 'Service',
                        widget.provider['service'] ?? ''),
                    const SizedBox(height: 8),
                    _ConfirmRow(
                        Icons.calendar_today, 'Date', _selectedDate),
                    const SizedBox(height: 8),
                    _ConfirmRow(
                        Icons.access_time, 'Time', _selectedTime),
                    const Divider(height: 20),
                    _ConfirmRow(
                      Icons.payments,
                      'Total',
                      'Rs. ${widget.totalPrice}',
                      valueColor: AppColors.accent,
                    ),
                  ]),
                ),
                const SizedBox(height: 24),

                // Track button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_today),
                    label: const TranslatedText('View My Bookings'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => context.go('/bookings'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.location_on),
                    label: const TranslatedText('Track Provider'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TrackingScreen(
                            providerName: widget.provider['name'],
                            providerLat: 24.9189,
                            providerLng: 67.0294,
                            userLat: 24.8607,
                            userLng: 67.0011,
                            service: widget.provider['service'] ?? 'Service',
                            estimatedTime: '15 mins',
                            bookingId: _bookingId,
                            firestoreDocId: _firestoreDocId,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── X button top-right ON the screen (not app bar) ──
        Positioned(
          top: 16,
          right: 16,
          child: GestureDetector(
            onTap: () {
              // Navigate directly to bookings tab
              context.go('/bookings');
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.12),
                ),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 22,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color? valueColor;
  const _ConfirmRow(this.icon, this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, size: 16, color: AppColors.accent),
    const SizedBox(width: 8),
    TranslatedText(label, style: TextStyle(color: AppColors.textSecondary, fontSize: Responsive.fontSize(context, 13))),
    const Spacer(),
    Text(value, style: TextStyle(
        fontWeight: FontWeight.bold, fontSize: Responsive.fontSize(context, 13),
        color: valueColor ?? AppColors.textPrimary)),
  ]);
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(fontSize: 11, color: isDark ? AppColors.textSecondaryDark : Colors.grey.shade600)),
      ],
    );
  }
}
