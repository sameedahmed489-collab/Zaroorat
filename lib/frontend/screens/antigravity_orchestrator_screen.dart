import 'package:flutter/material.dart';

import '../../app_colors.dart';
import '../../backend/models/antigravity_models.dart';
import '../../backend/services/antigravity_orchestrator_service.dart';
import '../utils/responsive.dart';
import 'provider_detail_screen.dart';
import 'booking_confirmation_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/favorites_provider.dart';

class AntigravityOrchestratorScreen extends StatefulWidget {
  const AntigravityOrchestratorScreen({super.key});

  @override
  State<AntigravityOrchestratorScreen> createState() =>
      _AntigravityOrchestratorScreenState();
}

class _AntigravityOrchestratorScreenState
    extends State<AntigravityOrchestratorScreen> {
  final _service = AntigravityOrchestratorService();
  final _controller = TextEditingController();

  Future<AntigravityWorkflowResult>? _workflow;
  final String _scenario = 'normal';



  String _selectedCity = 'Karachi';
  static const _cities = ['Karachi', 'Islamabad', 'Lahore', 'Rawalpindi', 'Peshawar', 'Quetta'];

  @override
  void initState() {
    super.initState();
    // Start with a blank workflow, wait for user input
    _workflow = null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runWorkflow({bool unfocus = true}) {
    if (unfocus) FocusScope.of(context).unfocus();
    if (_controller.text.trim().isEmpty) {
      setState(() {
        _workflow = null;
      });
      return;
    }
    setState(() {
      _workflow = _service.runWorkflow(
        input: _controller.text,
        scenario: _scenario,
        selectedCity: _selectedCity,
      );
    });
  }


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.backgroundDark : AppColors.background;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnDark,
        title: const Text(
          'Antigravity Orchestrator',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Run workflow',
            onPressed: _runWorkflow,
            icon: const Icon(Icons.play_arrow_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<AntigravityWorkflowResult>(
          future: _workflow,
          builder: (context, snapshot) {
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _Composer(
                    controller: _controller,
                    onRun: _runWorkflow,
                    selectedCity: _selectedCity,
                    cities: _cities,
                    onSelectCity: (city) {
                      setState(() {
                        _selectedCity = city;
                      });
                      _runWorkflow();
                    },
                  ),
                ),
                if (_workflow == null)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text(
                          'Enter a service request above to find workers.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                else if (snapshot.connectionState == ConnectionState.waiting)
                  SliverToBoxAdapter(
                    child: _WorkflowLoadingView(scenario: _scenario),
                  )
                else if (snapshot.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'Workflow failed: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else if (snapshot.hasData)
                  SliverToBoxAdapter(
                    child: _WorkflowView(result: snapshot.data!),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onRun;
  final String selectedCity;
  final List<String> cities;
  final ValueChanged<String> onSelectCity;

  const _Composer({
    required this.controller,
    required this.onRun,
    required this.selectedCity,
    required this.cities,
    required this.onSelectCity,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            maxLines: 4,
            minLines: 3,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: 'Service request',
              prefixIcon: const Icon(Icons.chat_bubble_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 12),
          
          // City Filter Chips
          Row(
            children: [
              const Icon(Icons.location_city, color: AppColors.accent, size: 16),
              const SizedBox(width: 6),
              const Text(
                'City:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: cities.length,
                    itemBuilder: (context, index) {
                      final city = cities[index];
                      final isSelected = city == selectedCity;
                      return GestureDetector(
                        onTap: () => onSelectCity(city),
                        child: Container(
                          margin: const EdgeInsets.only(right: 6.0),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.accent : Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? AppColors.accent : Colors.white.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            city,
                            style: TextStyle(
                              fontSize: 11,
                              color: isSelected ? Colors.black : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onRun,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Run Agent Workflow'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkflowView extends StatefulWidget {
  final AntigravityWorkflowResult result;

  const _WorkflowView({required this.result});

  @override
  State<_WorkflowView> createState() => _WorkflowViewState();
}

class _WorkflowViewState extends State<_WorkflowView> {
  String _sortCriteria = 'match'; // 'match', 'fee', 'distance', 'rating'

  Widget _sortChip(String label, String value, IconData icon) {
    final isSelected = _sortCriteria == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: ChoiceChip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(
          icon,
          size: 14,
          color: isSelected
              ? Colors.black
              : (isDark ? Colors.white60 : Colors.black54),
        ),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isSelected ? Colors.black : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: FontWeight.bold,
          ),
        ),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) {
            setState(() {
              _sortCriteria = value;
            });
          }
        },
        selectedColor: AppColors.accent,
        backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortedProviders = List<ProviderMatch>.from(widget.result.rankedProviders);
    if (_sortCriteria == 'fee') {
      sortedProviders.sort((a, b) => a.provider.baseRate.compareTo(b.provider.baseRate));
    } else if (_sortCriteria == 'distance') {
      sortedProviders.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    } else if (_sortCriteria == 'rating') {
      sortedProviders.sort((a, b) => b.provider.rating.compareTo(a.provider.rating));
    } else {
      sortedProviders.sort((a, b) => b.totalScore.compareTo(a.totalScore));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IntentPanel(intent: widget.result.intent),
          if (widget.result.fallbackMessages.isNotEmpty) ...[
            const SizedBox(height: 12),
            _FallbackPanel(messages: widget.result.fallbackMessages),
          ],
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle(
                icon: Icons.leaderboard_rounded,
                title: 'Available Workers',
              ),
              if (sortedProviders.isNotEmpty)
                Text(
                  '${sortedProviders.length} found',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (sortedProviders.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _sortChip('Best Match', 'match', Icons.auto_awesome),
                  _sortChip('Lowest Fee', 'fee', Icons.payments_outlined),
                  _sortChip('Closest', 'distance', Icons.near_me_outlined),
                  _sortChip('Top Rated', 'rating', Icons.star_border_rounded),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (sortedProviders.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No workers found for this criteria in the selected city.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...sortedProviders.map((match) => _ProviderMatchCard(match: match)),
          const SizedBox(height: 24),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              title: const Text(
                'Simulated Agent steps & reasoning trace',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textSecondary,
                ),
              ),
              leading: const Icon(Icons.settings_suggest, color: AppColors.textSecondary),
              childrenPadding: const EdgeInsets.only(top: 8),
              children: [
                if (widget.result.quote != null) ...[
                  _QuotePanel(quote: widget.result.quote!),
                  const SizedBox(height: 12),
                ],
                _BookingPanel(booking: widget.result.booking),
                const SizedBox(height: 12),
                _DisputePanel(dispute: widget.result.dispute),
                const SizedBox(height: 12),
                _OptimizationPanel(optimization: widget.result.optimization),
                const SizedBox(height: 12),
                _TracePanel(trace: widget.result.trace),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IntentPanel extends StatelessWidget {
  final ServiceIntent intent;

  const _IntentPanel({required this.intent});

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBadge(icon: Icons.psychology_alt_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      intent.serviceType,
                      style: TextStyle(
                        fontSize: Responsive.fontSize(context, 20),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${intent.location} - ${intent.preferredDate} - ${intent.preferredTimeWindow}',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              _ConfidenceRing(value: intent.confidence),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricPill(icon: Icons.language, label: intent.detectedLanguage),
              _MetricPill(
                icon: Icons.flash_on,
                label: 'Urgency ${intent.urgency}',
              ),
              _MetricPill(icon: Icons.build, label: intent.complexity),
              _MetricPill(
                icon: Icons.payments,
                label: 'Budget ${intent.budget}',
              ),
            ],
          ),
          if (intent.constraints.isNotEmpty ||
              intent.preferences.isNotEmpty) ...[
            const SizedBox(height: 12),
            _CompactList(
              title: 'Constraints and preferences',
              items: [...intent.constraints, ...intent.preferences],
            ),
          ],
          if (intent.needsConfirmation) ...[
            const SizedBox(height: 12),
            _WarningBox(title: 'Confirm', items: intent.confirmationQuestions),
          ],
        ],
      ),
    );
  }
}

class _FallbackPanel extends StatelessWidget {
  final List<String> messages;

  const _FallbackPanel({required this.messages});

  @override
  Widget build(BuildContext context) {
    return _WarningBox(title: 'Fallback', items: messages);
  }
}

class _ProviderMatchCard extends StatelessWidget {
  final ProviderMatch match;

  const _ProviderMatchCard({required this.match});

  @override
  Widget build(BuildContext context) {
    final provider = match.provider;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final providerMap = {
      'id': provider.id,
      'name': provider.name,
      'service': provider.serviceType,
      'location': provider.location,
      'lat': provider.lat,
      'lng': provider.lng,
      'rating': provider.rating,
      'reviewCount': provider.reviewCount,
      'price': provider.baseRate,
      'specializations': provider.specializations,
      'tools': provider.tools,
      'certifications': provider.certifications,
      'availableSlots': provider.availableSlots,
      'bookedSlots': provider.bookedSlots,
      'recentReviewSignals': provider.recentReviewSignals,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProviderDetailScreen(provider: providerMap),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row: Name & ID
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            provider.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${provider.id}',
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Consumer(
                      builder: (context, ref, child) {
                        final isFav = ref.watch(favoritesProvider).favoriteWorkers.contains(provider.id);
                        return IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? Colors.green : AppColors.textSecondary,
                            size: 20,
                          ),
                          onPressed: () {
                            ref.read(favoritesProvider.notifier).toggleWorker(provider.id);
                          },
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),

                // Experience / Certifications / Specs
                Row(
                  children: [
                    const Icon(Icons.verified, size: 16, color: Colors.green),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        provider.certifications.isNotEmpty
                            ? '${provider.certifications.first} • ${provider.specializations.take(2).join(", ")}'
                            : 'Verified ${provider.serviceType} • ${provider.specializations.take(2).join(", ")}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Ratings & Reviews
                Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      provider.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${provider.reviewCount} reviews)',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Distance and Base Price Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 16, color: AppColors.error),
                        const SizedBox(width: 4),
                        Text(
                          '${provider.location} (${match.distanceKm.toStringAsFixed(1)} km away)',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Rs. ${provider.baseRate}',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Book Now Button
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookingConfirmationScreen(
                            provider: providerMap,
                            isUrdu: false,
                            totalPrice: provider.baseRate,
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.calendar_month, size: 18, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'Book Now',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuotePanel extends StatelessWidget {
  final PriceQuote quote;

  const _QuotePanel({required this.quote});

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(icon: Icons.receipt_long, title: 'Dynamic Quote'),
          const SizedBox(height: 10),
          ...quote.lineItems.entries
              .where((entry) => entry.value != 0)
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(child: Text(entry.key)),
                      Text(
                        _formatPrice(entry.value),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: entry.value < 0 ? AppColors.success : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
              ),
              Text(
                'Rs. ${quote.total}',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _CompactList(title: 'Fairness', items: quote.fairnessNotes),
        ],
      ),
    );
  }
}

class _BookingPanel extends StatelessWidget {
  final BookingSimulation booking;

  const _BookingPanel({required this.booking});

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionTitle(icon: Icons.fact_check, title: 'Booking'),
              const Spacer(),
              _StatusPill(status: booking.status),
            ],
          ),
          const SizedBox(height: 10),
          _DetailRow(label: 'Booking ID', value: booking.bookingId),
          _DetailRow(label: 'Provider', value: booking.providerName),
          _DetailRow(label: 'Slot', value: booking.slot),
          if (booking.fallbackNotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            _WarningBox(
              title: 'Booking fallback',
              items: booking.fallbackNotes,
            ),
          ],
          const SizedBox(height: 12),
          _CompactList(title: 'Actions', items: booking.actions),
          const SizedBox(height: 12),
          _CompactList(title: 'Reminders', items: booking.reminders),
          const SizedBox(height: 12),
          _CompactList(
            title: 'Service quality loop',
            items: booking.serviceProgress,
          ),
          const SizedBox(height: 12),
          _CompactList(
            title: 'Completion checklist',
            items: booking.completionChecklist,
          ),
          const SizedBox(height: 12),
          _CompactList(title: 'Evidence', items: booking.evidencePlaceholders),
          const SizedBox(height: 12),
          _CompactList(title: 'Feedback', items: booking.feedbackPrompts),
        ],
      ),
    );
  }
}

class _DisputePanel extends StatelessWidget {
  final DisputeResolution dispute;

  const _DisputePanel({required this.dispute});

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(icon: Icons.gavel, title: 'Dispute'),
          const SizedBox(height: 10),
          Text(
            dispute.issue,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(dispute.decision),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetricPill(
                icon: Icons.support_agent,
                label: dispute.escalationLevel,
              ),
              _MetricPill(
                icon: Icons.currency_rupee,
                label: 'Refund ${dispute.refundAmount}',
              ),
              _MetricPill(
                icon: Icons.block,
                label: dispute.blacklistRecommended
                    ? 'Blacklist review'
                    : 'No blacklist',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CompactList(title: 'Resolution actions', items: dispute.actions),
          const SizedBox(height: 12),
          _CompactList(
            title: 'Reputation impact',
            items: dispute.reputationImpact,
          ),
        ],
      ),
    );
  }
}

class _OptimizationPanel extends StatelessWidget {
  final ProviderOptimization optimization;

  const _OptimizationPanel({required this.optimization});

  @override
  Widget build(BuildContext context) {
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.balance,
            title: 'Provider Optimization',
          ),
          const SizedBox(height: 10),
          Text(optimization.workloadSummary),
          const SizedBox(height: 10),
          _FactorBar(
            label: 'Utilization',
            value: optimization.utilizationPercent.toDouble(),
          ),
          const SizedBox(height: 10),
          Text(
            optimization.demandForecast,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _CompactList(
            title: 'Recommended slots',
            items: optimization.recommendedSlots,
          ),
          const SizedBox(height: 12),
          _CompactList(
            title: 'Fair opportunity',
            items: optimization.fairnessNotes,
          ),
        ],
      ),
    );
  }
}

class _TracePanel extends StatelessWidget {
  final List<AntigravityTraceStep> trace;

  const _TracePanel({required this.trace});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            icon: Icons.account_tree,
            title: 'Antigravity Trace',
          ),
          const SizedBox(height: 8),
          ...trace.asMap().entries.map((entry) {
            final index = entry.key + 1;
            final step = entry.value;
            return Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: step.severity == 'warning'
                    ? AppColors.warning.withValues(alpha: 0.08)
                    : (isDark ? AppColors.surfaceDark : AppColors.surface),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: step.severity == 'warning'
                      ? AppColors.warning.withValues(alpha: 0.35)
                      : (isDark ? AppColors.dividerDark : AppColors.divider),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: step.severity == 'warning'
                            ? AppColors.warning
                            : AppColors.primary,
                        child: Text(
                          '$index',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  step.phase,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                 if (step.geminiUsed)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.purple.withValues(alpha: 0.4),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.auto_awesome,
                                          size: 10,
                                          color: Colors.purpleAccent,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Gemini AI',
                                          style: TextStyle(
                                            color: Colors.purpleAccent,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(step.decision),
                          ],
                        ),
                      ),
                      Text(
                        '${(step.confidence * 100).round()}%',
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(step.rationale, style: const TextStyle(height: 1.35)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...step.inputs.entries.map(
                        (item) =>
                            _TraceChip(label: '${item.key}: ${item.value}'),
                      ),
                      ...step.outputs.entries.map(
                        (item) =>
                            _TraceChip(label: '${item.key}: ${item.value}'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _Surface extends StatelessWidget {
  final Widget child;

  const _Surface({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
      ],
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;

  const _IconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppColors.accent),
    );
  }
}

class _ConfidenceRing extends StatelessWidget {
  final double value;

  const _ConfidenceRing({required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value,
            strokeWidth: 6,
            color: value >= 0.62 ? AppColors.accent : AppColors.warning,
            backgroundColor: AppColors.divider,
          ),
          Text(
            '${(value * 100).round()}%',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetricPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.divider,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final isGood = status == 'confirmed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (isGood ? AppColors.success : AppColors.warning).withValues(
          alpha: 0.12,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: isGood ? AppColors.success : AppColors.warning,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _WarningBox extends StatelessWidget {
  final String title;
  final List<String> items;

  const _WarningBox({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: _CompactList(title: title, items: items),
    );
  }
}

class _CompactList extends StatelessWidget {
  final String title;
  final List<String> items;

  const _CompactList({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
        ),
        const SizedBox(height: 6),
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: SizedBox(
                    width: 5,
                    height: 5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(item, style: const TextStyle(height: 1.3)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _FactorBar extends StatelessWidget {
  final String label;
  final double value;

  const _FactorBar({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 100.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: clamped / 100,
                color: clamped >= 70
                    ? AppColors.accent
                    : clamped >= 45
                    ? AppColors.warning
                    : AppColors.error,
                backgroundColor: AppColors.divider,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            child: Text(
              clamped.toStringAsFixed(0),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TraceChip extends StatelessWidget {
  final String label;

  const _TraceChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
      ),
    );
  }
}


String _formatPrice(int amount) {
  if (amount < 0) return '-Rs. ${amount.abs()}';
  return 'Rs. $amount';
}

class _WorkflowLoadingView extends StatefulWidget {
  final String scenario;
  const _WorkflowLoadingView({required this.scenario});

  @override
  State<_WorkflowLoadingView> createState() => _WorkflowLoadingViewState();
}

class _WorkflowLoadingViewState extends State<_WorkflowLoadingView>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.cardDark : Colors.white;
    final dividerColor = isDark ? AppColors.dividerDark : AppColors.divider;

    final bool isDispute = widget.scenario == 'dispute';

    final steps = [
      _LoadingStepData(
        phase: 'Intent understanding',
        isGemini: true,
      ),
      _LoadingStepData(
        phase: 'Provider discovery',
        isGemini: false,
      ),
      _LoadingStepData(
        phase: 'Provider selection reasoning',
        isGemini: false,
      ),
      _LoadingStepData(
        phase: 'Price estimation',
        isGemini: false,
      ),
      _LoadingStepData(
        phase: 'Scheduling conflict check',
        isGemini: false,
      ),
      _LoadingStepData(
        phase: 'Confirmation actions',
        isGemini: true,
      ),
      if (isDispute)
        _LoadingStepData(
          phase: 'Dispute escalation',
          isGemini: true,
        ),
      _LoadingStepData(
        phase: 'Provider-side optimization',
        isGemini: false,
      ),
    ];

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dividerColor),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Orchestrator Executing...',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Running agent reasoning traces asynchronously',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.account_tree, color: AppColors.accent, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Antigravity Trace Execution',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...steps.asMap().entries.map((entry) {
                final index = entry.key + 1;
                final step = entry.value;

                return Opacity(
                  opacity: _animation.value,
                  child: Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: AppColors.primary,
                              child: Text(
                                '$index',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                step.phase,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                            if (step.isGemini)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.purple.withValues(alpha: 0.4),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome,
                                      size: 10,
                                      color: Colors.purpleAccent,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Gemini AI',
                                      style: TextStyle(
                                        color: isDark ? Colors.purpleAccent : Colors.purple,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (step.isGemini) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(width: 34),
                              const SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: Colors.purpleAccent,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'AI thinking...',
                                style: TextStyle(
                                  color: isDark ? Colors.purpleAccent.withValues(alpha: 0.8) : Colors.purple,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(width: 34),
                              Text(
                                'Processing...',
                                style: TextStyle(
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        ]
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _LoadingStepData {
  final String phase;
  final bool isGemini;
  _LoadingStepData({required this.phase, required this.isGemini});
}
