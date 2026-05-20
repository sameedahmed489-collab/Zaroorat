import 'dart:math';

import '../models/antigravity_models.dart';
import 'gemini_service.dart';

class AntigravityOrchestratorService {
  final _gemini = GeminiService();

  static const String defaultRequest =
      'AC bilkul kaam nahi kar raha, kal subah G-13 mein technician chahiye, budget zyada nahi hai.';

  Future<AntigravityWorkflowResult> runWorkflow({
    required String input,
    String scenario = 'normal',
    String? selectedCity,
  }) async {
    final trace = <AntigravityTraceStep>[];
    final fallbackMessages = <String>[];
    final request = input.trim().isEmpty ? defaultRequest : input.trim();

    var intent = _parseIntent(request, scenario);
    var rationaleText = 'Parsed noisy multilingual text, extracted service, area, time, urgency, budget and job complexity.';
    var geminiUsedForIntent = false;

    if (intent.confidence < 0.55) {
      try {
        final geminiIntent = await _gemini.parseUserRequest(request);
        if (geminiIntent.confidence >= 0.0) {
          final String resolvedService = 
              (geminiIntent.serviceType == 'General' || geminiIntent.serviceType == 'General service')
                  ? (intent.serviceType != 'General service' ? intent.serviceType : 'General service')
                  : geminiIntent.serviceType;

          final String resolvedLocation = 
              (geminiIntent.location == 'Unknown' || geminiIntent.location == 'Unknown area')
                  ? (intent.location != 'Unknown area' ? intent.location : 'Unknown area')
                  : geminiIntent.location;

          intent = ServiceIntent(
            rawInput: intent.rawInput,
            normalizedInput: intent.normalizedInput,
            detectedLanguage: intent.detectedLanguage,
            serviceType: resolvedService,
            location: resolvedLocation,
            urgency: geminiIntent.urgency,
            preferredDate: intent.preferredDate,
            preferredTimeWindow: intent.preferredTimeWindow,
            budget: geminiIntent.budget,
            complexity: intent.complexity,
            confidence: max(intent.confidence, geminiIntent.confidence),
            constraints: intent.constraints,
            preferences: intent.preferences,
            confirmationQuestions: intent.confirmationQuestions,
          );
          rationaleText = 'Gemini enriched low-confidence parse.';
          geminiUsedForIntent = true;
        }
      } catch (_) {}
    }

    _addTrace(
      trace,
      phase: 'Intent understanding',
      decision: '${intent.serviceType} in ${intent.location}',
      rationale: rationaleText,
      confidence: intent.confidence,
      inputs: {'raw': intent.rawInput, 'language': intent.detectedLanguage},
      outputs: {
        'service': intent.serviceType,
        'time': '${intent.preferredDate} ${intent.preferredTimeWindow}',
        'complexity': intent.complexity,
      },
      severity: intent.needsConfirmation ? 'warning' : 'info',
      geminiUsed: geminiUsedForIntent,
    );

    final userLocation = _resolveLocation(intent.location);
    final String fallbackCity = (selectedCity != null && selectedCity.toLowerCase() != 'all') 
        ? selectedCity 
        : 'Karachi';
    if (userLocation == null) {
      fallbackMessages.add(
        'Location was not exact, so Antigravity used $fallbackCity as the demo fallback.',
      );
    }
    final origin = userLocation ?? 
        (_knownLocations[fallbackCity.toLowerCase()] ?? _knownLocations['karachi']!);

    if (scenario == 'maps_failure') {
      fallbackMessages.add(
        'Google Maps/Places lookup failed, so Antigravity continued with cached provider data and haversine travel estimates.',
      );
    }

    var discovered = _discoverProviders(intent);
    if (selectedCity != null && selectedCity.toLowerCase() != 'all' && selectedCity.toLowerCase() != 'all cities' && selectedCity.trim().isNotEmpty) {
      discovered = discovered.where((p) => _isProviderInCity(p, selectedCity)).toList();
    }

    _addTrace(
      trace,
      phase: 'Provider discovery',
      decision: '${discovered.length} provider candidates loaded',
      rationale:
          'Used mock provider data compatible with Google Places fields; Maps failure falls back to cached coordinates.',
      confidence: scenario == 'maps_failure' ? 0.68 : 0.91,
      inputs: {
        'service': intent.serviceType,
        'area': intent.location,
        'api_mode': scenario == 'maps_failure'
            ? 'cache fallback'
            : 'mock places',
      },
      outputs: {
        'candidate_count': '${discovered.length}',
        'fallbacks': fallbackMessages.length.toString(),
      },
      severity: scenario == 'maps_failure' ? 'warning' : 'info',
    );

    final ranked = _rankProviders(
      providers: discovered,
      origin: origin,
      intent: intent,
      scenario: scenario,
    );

    final top = ranked.isEmpty ? null : ranked.first;
    _addTrace(
      trace,
      phase: 'Provider selection reasoning',
      decision: top == null
          ? 'No suitable provider'
          : '${top.provider.name} scored ${top.totalScore.toStringAsFixed(1)}',
      rationale: top == null
          ? 'No provider matched the detected service.'
          : top.rationale.join(' '),
      confidence: top == null ? 0.24 : min(0.98, top.totalScore / 100),
      inputs: {
        'factors':
            'distance, availability, rating, recency, reliability, skill, price, capacity, cancellation, preference, risk',
      },
      outputs: {
        'top_provider': top?.provider.name ?? 'none',
        'travel_minutes': top?.travelMinutes.toString() ?? 'n/a',
      },
      severity: top == null ? 'warning' : 'info',
    );

    final quote = top == null ? null : _buildQuote(top, intent, scenario);
    if (quote != null && top != null) {
      _addTrace(
        trace,
        phase: 'Price estimation',
        decision: 'Transparent quote Rs. ${quote.total}',
        rationale:
            'Combined provider rate, visit fee, complexity, distance, urgency, demand, surge cap and budget-sensitive discount.',
        confidence: 0.87,
        inputs: {
          'budget': intent.budget,
          'urgency': intent.urgency,
          'distance_km': top.distanceKm.toStringAsFixed(1),
        },
        outputs: {
          'total': 'Rs. ${quote.total}',
          'discounts': 'Rs. ${quote.loyaltyDiscount + quote.budgetAdjustment}',
        },
      );
    }

    final booking = await _simulateBooking(
      rankedProviders: ranked,
      quote: quote,
      intent: intent,
      scenario: scenario,
    );
    _addTrace(
      trace,
      phase: 'Scheduling conflict check',
      decision: booking.status,
      rationale:
          'Checked provider slots, booked jobs, travel-time buffer and alternate windows before confirming.',
      confidence: booking.status == 'confirmed' ? 0.9 : 0.73,
      inputs: {
        'requested_window':
            '${intent.preferredDate} ${intent.preferredTimeWindow}',
      },
      outputs: {'slot': booking.slot, 'provider': booking.providerName},
      severity: booking.status == 'confirmed' ? 'info' : 'warning',
    );
    _addTrace(
      trace,
      phase: 'Confirmation actions',
      decision: booking.bookingId,
      rationale:
          'Simulated booking confirmation, calendar update, WhatsApp/SMS, receipt and database/spreadsheet write.',
      confidence: scenario == 'payment_failure' ? 0.62 : 0.91,
      inputs: {'status': booking.status},
      outputs: {'actions': booking.actions.take(3).join(' | ')},
      severity: scenario == 'payment_failure' ? 'warning' : 'info',
      geminiUsed: booking.status != 'waitlisted',
    );

    final dispute = await _resolveDispute(
      topProvider: top,
      quote: quote,
      scenario: scenario,
    );
    _addTrace(
      trace,
      phase: 'Dispute escalation',
      decision: dispute.escalationLevel,
      rationale:
          'Applied complaint type, evidence placeholder, quote variance, provider history and refund policy.',
      confidence: scenario == 'dispute' ? 0.82 : 0.9,
      inputs: {'issue': dispute.issue},
      outputs: {
        'decision': dispute.decision,
        'refund': 'Rs. ${dispute.refundAmount}',
      },
      severity: scenario == 'dispute' ? 'warning' : 'info',
      geminiUsed: scenario == 'dispute',
    );

    final optimization = _optimizeProviderWorkload(top, ranked);
    _addTrace(
      trace,
      phase: 'Provider-side optimization',
      decision: '${optimization.utilizationPercent}% utilization',
      rationale:
          'Balanced user fit with fair earning opportunity, capacity and demand forecast.',
      confidence: 0.86,
      inputs: {'ranked_count': ranked.length.toString()},
      outputs: {'forecast': optimization.demandForecast},
    );

    if (fallbackMessages.isNotEmpty || intent.needsConfirmation) {
      _addTrace(
        trace,
        phase: 'Fallback behavior',
        decision: 'Fallback/confirmation active',
        rationale:
            'Antigravity continues with safe defaults while asking only the missing confirmation questions.',
        confidence: 0.7,
        inputs: {
          'fallback_count': fallbackMessages.length.toString(),
          'questions': intent.confirmationQuestions.length.toString(),
        },
        outputs: {'mode': 'degraded but usable'},
        severity: 'warning',
      );
    }

    return AntigravityWorkflowResult(
      scenario: scenario,
      intent: intent,
      rankedProviders: ranked,
      quote: quote,
      booking: booking,
      dispute: dispute,
      optimization: optimization,
      trace: trace,
      fallbackMessages: fallbackMessages,
    );
  }

  ServiceIntent _parseIntent(String input, String scenario) {
    final normalized = _normalize(input);
    final detectedLanguage = _detectLanguage(input, normalized);
    final service = _detectService(normalized);
    final location = _detectLocation(normalized);
    final date = _detectPreferredDate(normalized);
    final window = _detectPreferredWindow(normalized);
    final urgency = _detectUrgency(normalized);
    final budget = _detectBudget(normalized);
    final complexity = _classifyComplexity(normalized, service);
    final constraints = _extractConstraints(normalized);
    final preferences = _extractPreferences(normalized);
    final questions = <String>[];

    double confidence = 0.08;
    if (service != 'General service') confidence += 0.32;
    if (location != 'Unknown area') confidence += 0.2;
    if (date != 'ASAP') confidence += 0.12;
    if (window != 'Flexible') confidence += 0.12;
    if (budget != 'medium') confidence += 0.07;
    if (urgency != 'medium') confidence += 0.05;
    if (detectedLanguage != 'Unknown') confidence += 0.04;

    if (service == 'General service') {
      questions.add(
        'Which service do you need: AC, plumbing, electrician, tutor, beautician, driver or mechanic?',
      );
    }
    if (location == 'Unknown area') {
      questions.add('Which area or sector should I search in?');
    }
    if (window == 'Flexible') {
      questions.add(
        'What time window works best: morning, afternoon or evening?',
      );
    }
    if (budget == 'low' && complexity == 'complex') {
      questions.add(
        'Your budget is tight for a complex job; should I prioritize lower price or higher reliability?',
      );
    }

    if (scenario == 'low_confidence') {
      confidence = min(confidence, 0.45);
      questions.add(
        'I am not fully sure about the request. Please confirm service, area and preferred time.',
      );
    }

    return ServiceIntent(
      rawInput: input,
      normalizedInput: normalized,
      detectedLanguage: detectedLanguage,
      serviceType: service,
      location: location,
      urgency: urgency,
      preferredDate: date,
      preferredTimeWindow: window,
      budget: budget,
      complexity: complexity,
      confidence: confidence.clamp(0.0, 0.98),
      constraints: constraints,
      preferences: preferences,
      confirmationQuestions: questions,
    );
  }

  ProviderCandidate _scaleCandidate(ProviderCandidate p) {
    return ProviderCandidate(
      id: p.id,
      name: p.name,
      serviceType: p.serviceType,
      location: p.location,
      lat: p.lat,
      lng: p.lng,
      rating: p.rating,
      reviewCount: p.reviewCount,
      reviewRecencyDays: p.reviewRecencyDays,
      reliabilityScore: p.reliabilityScore,
      onTimeScore: p.onTimeScore,
      cancellationRate: p.cancellationRate,
      riskScore: p.riskScore,
      baseRate: (p.baseRate * 0.4).round(),
      capacityPerDay: p.capacityPerDay,
      bookedJobsToday: p.bookedJobsToday,
      acceptsBudgetJobs: p.acceptsBudgetJobs,
      specializations: p.specializations,
      tools: p.tools,
      certifications: p.certifications,
      availableSlots: p.availableSlots,
      bookedSlots: p.bookedSlots,
      recentReviewSignals: p.recentReviewSignals,
    );
  }

  List<ProviderCandidate> _discoverProviders(ServiceIntent intent) {
    final service = intent.serviceType.toLowerCase();
    final List<ProviderCandidate> candidates;
    if (service == 'general service') {
      candidates = List.of(_mockProviders);
    } else {
      final serviceWord = service.split(' ').first;

      // Primary match — exact service type or specialization
      final primary = _mockProviders.where((p) {
        final pService = p.serviceType.toLowerCase();
        final specs = p.specializations.join(' ').toLowerCase();
        return pService.contains(serviceWord) ||
            service.contains(pService.split(' ').first) ||
            specs.contains(serviceWord);
      }).toList();

      candidates = primary;
    }

    return candidates.map(_scaleCandidate).toList();
  }

  List<ProviderMatch> _rankProviders({
    required List<ProviderCandidate> providers,
    required _Location origin,
    required ServiceIntent intent,
    required String scenario,
  }) {
    final matches = <ProviderMatch>[];

    for (final provider in providers) {
      final distanceKm = _distanceKm(
        origin.lat,
        origin.lng,
        provider.lat,
        provider.lng,
      );

      // Skip providers more than 60 km away — they are in a different city
      if (distanceKm > 60) continue;

      final travelMinutes = max(8, (distanceKm / 24 * 60 + 7).round());
      final slotDecision = _findSlot(
        provider: provider,
        intent: intent,
        travelMinutes: travelMinutes,
        scenario: scenario,
      );
      final skillFit = _skillFit(provider, intent);
      final priceFit = _priceFit(provider, intent);
      final preferenceFit = _preferenceFit(provider, intent);
      final capacityScore = provider.capacityPerDay == 0
          ? 0.0
          : (provider.remainingCapacity / provider.capacityPerDay * 100).clamp(
              0.0,
              100.0,
            );

      final factorScores = <String, double>{
        // Score: 100 at 0km, 80 at 5km, 60 at 10km, 40 at 20km, 0 at 50km+
        'Distance': (100 - distanceKm * 2).clamp(0.0, 100.0),
        'Availability': slotDecision.selectedSlot == null
            ? (slotDecision.alternateSlots.isEmpty ? 18.0 : 55.0)
            : (slotDecision.hasConflict ? 48.0 : 100.0),
        'Rating': (provider.rating / 5 * 100).clamp(0.0, 100.0),
        'Review recency': (100 - provider.reviewRecencyDays * 2.5).clamp(
          35.0,
          100.0,
        ),
        'Reliability':
            ((provider.reliabilityScore + provider.onTimeScore) / 2 * 100)
                .clamp(0.0, 100.0),
        'Skill fit': skillFit * 100,
        'Price fit': priceFit * 100,
        'Capacity': capacityScore,
        'Cancellation': ((1 - provider.cancellationRate) * 100).clamp(
          0.0,
          100.0,
        ),
        'Preference': preferenceFit * 100,
        'Risk': ((1 - provider.riskScore) * 100).clamp(0.0, 100.0),
      };

      final weights = <String, double>{
        'Distance': 0.11,
        'Availability': 0.14,
        'Rating': 0.08,
        'Review recency': 0.06,
        'Reliability': 0.13,
        'Skill fit': 0.15,
        'Price fit': intent.budget == 'low' ? 0.14 : 0.1,
        'Capacity': 0.07,
        'Cancellation': 0.06,
        'Preference': 0.05,
        'Risk': 0.05,
      };

      final totalWeight = weights.values.fold<double>(
        0,
        (sum, value) => sum + value,
      );
      final totalScore =
          factorScores.entries.fold<double>(
            0,
            (sum, entry) => sum + entry.value * (weights[entry.key] ?? 0),
          ) /
          totalWeight;

      final riskFlags = <String>[
        if (provider.cancellationRate > 0.14) 'High cancellation rate',
        if (provider.reviewRecencyDays < 4 &&
            provider.recentReviewSignals.any(
              (signal) => signal.toLowerCase().contains('late'),
            ))
          'Recent lateness review',
        if (provider.riskScore > 0.35) 'Elevated risk score',
        if (provider.remainingCapacity <= 0) 'At capacity',
      ];

      final rationale = <String>[
        '${provider.name} matches ${intent.complexity} ${intent.serviceType} work with ${(skillFit * 100).round()} skill fit.',
        'Travel estimate is ${distanceKm.toStringAsFixed(1)} km / $travelMinutes min.',
        'Reliability ${((provider.reliabilityScore + provider.onTimeScore) / 2 * 100).round()} and cancellation ${(provider.cancellationRate * 100).round()}%.',
        if (intent.budget == 'low')
          'Budget-sensitive ranking gave price fit ${(priceFit * 100).round()} extra weight.',
      ];

      matches.add(
        ProviderMatch(
          provider: provider,
          totalScore: totalScore,
          distanceKm: distanceKm,
          travelMinutes: travelMinutes,
          selectedSlot: slotDecision.selectedSlot,
          alternateSlots: slotDecision.alternateSlots,
          factorScores: factorScores,
          rationale: rationale,
          riskFlags: riskFlags,
          hasSchedulingConflict: slotDecision.hasConflict,
        ),
      );
    }

    matches.sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return matches;
  }

  PriceQuote _buildQuote(
    ProviderMatch match,
    ServiceIntent intent,
    String scenario,
  ) {
    final provider = match.provider;
    final double scale = 0.4; // 60% price cut for lower worker rates

    final complexityFee = ((switch (intent.complexity) {
      'complex' => 900,
      'intermediate' => 550,
      _ => 250,
    }) * scale).round();
    final visitFee = (350 * scale).round();
    // Rs. 25/km, capped at Rs. 400 — protects against cross-city price blowout
    final distanceFee = ((match.distanceKm > 50
        ? 400
        : max(0, (match.distanceKm * 25).round()).clamp(0, 400)) * scale).round();
    final urgencyFee = ((intent.urgency == 'high'
        ? 400
        : intent.urgency == 'low'
        ? 0
        : 150) * scale).round();
    final demandFee = ((provider.remainingCapacity <= 1 ? 250 : 100) * scale).round();
    final surgeFee = ((scenario == 'no_provider'
        ? 300
        : intent.preferredTimeWindow.contains('Morning') &&
              intent.serviceType == 'AC repair'
        ? 150
        : 0) * scale).round();
    final platformFee = (100 * scale).round();
    final loyaltyDiscount = (100 * scale).round();
    final budgetAdjustment = ((intent.budget == 'low' ? 200 : 0) * scale).round();
    
    // provider.baseRate is already scaled down to 40% at candidate discovery,
    // so we can use it directly as providerBaseRate!
    final rawTotal =
        provider.baseRate +
        visitFee +
        complexityFee +
        distanceFee +
        urgencyFee +
        demandFee +
        surgeFee +
        platformFee -
        loyaltyDiscount -
        budgetAdjustment;

    return PriceQuote(
      providerBaseRate: provider.baseRate,
      visitFee: visitFee,
      complexityFee: complexityFee,
      distanceFee: distanceFee,
      urgencyFee: urgencyFee,
      demandFee: demandFee,
      surgeFee: surgeFee,
      platformFee: platformFee,
      loyaltyDiscount: loyaltyDiscount,
      budgetAdjustment: budgetAdjustment,
      total: _roundTo50(max(provider.baseRate, rawTotal)),
      fairnessNotes: [
        'Provider keeps base rate plus complexity compensation.',
        'Surge is capped and shown separately instead of hidden markup.',
        if (intent.budget == 'low')
          'Budget-sensitive adjustment lowers user total without cutting provider base pay.',
      ],
    );
  }

  Future<BookingSimulation> _simulateBooking({
    required List<ProviderMatch> rankedProviders,
    required PriceQuote? quote,
    required ServiceIntent intent,
    required String scenario,
  }) async {
    if (rankedProviders.isEmpty || quote == null) {
      return BookingSimulation(
        bookingId: 'ZR-WAIT-${DateTime.now().millisecondsSinceEpoch % 10000}',
        status: 'waitlisted',
        providerName: 'No provider assigned',
        slot: '${intent.preferredDate} ${intent.preferredTimeWindow}',
        actions: const [
          'Created waitlist record',
          'Asked user to widen time window',
          'Scheduled retry scan in 15 minutes',
        ],
        reminders: const ['Notify user when a provider accepts'],
        receiptLines: const ['No charge until provider is assigned'],
        fallbackNotes: const ['No matching provider found.'],
        serviceProgress: const ['Waiting for provider acceptance'],
        completionChecklist: const ['Checklist unlocks after assignment'],
        evidencePlaceholders: const ['Evidence slot reserved'],
        feedbackPrompts: const ['Feedback unlocks after service completion'],
      );
    }

    final top = rankedProviders.first;
    ProviderMatch assigned = top;
    String status = 'confirmed';
    final fallbackNotes = <String>[];
    final actions = <String>[];

    if (scenario == 'no_provider' ||
        !rankedProviders.any((match) => match.canBookRequestedWindow)) {
      status = 'waitlisted';
      fallbackNotes.add('No provider is free in the requested window.');
      actions.add(
        'Added request to waitlist for ${intent.preferredDate} ${intent.preferredTimeWindow}',
      );
      actions.add('Suggested alternates from the closest reliable providers');
    } else if (scenario == 'provider_cancelled') {
      final replacement = rankedProviders
          .skip(1)
          .firstWhere(
            (match) => match.canBookRequestedWindow,
            orElse: () => top,
          );
      assigned = replacement;
      status = replacement.provider.id == top.provider.id
          ? 'waitlisted'
          : 'rescheduled';
      fallbackNotes.add('${top.provider.name} cancelled after confirmation.');
      actions.add('Released original calendar hold');
      actions.add('Auto-rescheduled to ${assigned.provider.name}');
    } else if (scenario == 'double_booking' || top.hasSchedulingConflict) {
      final replacement = rankedProviders.firstWhere(
        (match) => match.canBookRequestedWindow,
        orElse: () => top,
      );
      assigned = replacement;
      status = replacement.provider.id == top.provider.id
          ? 'alternate_slot_required'
          : 'rescheduled';
      fallbackNotes.add(
        'Requested slot overlapped with another booking plus travel buffer.',
      );
      actions.add('Blocked double booking');
      actions.add('Moved user to the safest available slot/provider');
    } else if (scenario == 'payment_failure') {
      status = 'payment_pending';
      fallbackNotes.add(
        'Payment confirmation failed; booking is held for 10 minutes.',
      );
      actions.add(
        'Held provider slot without charging provider capacity permanently',
      );
    }

    final slot =
        assigned.selectedSlot ??
        (assigned.alternateSlots.isNotEmpty
            ? assigned.alternateSlots.first
            : '${intent.preferredDate} ${intent.preferredTimeWindow}');
    final bookingId = 'ZR-AG-${DateTime.now().millisecondsSinceEpoch % 100000}';

    var confirmationMsg = 'Confirmed provider assignment: ${assigned.provider.name}';
    try {
      confirmationMsg = await _gemini.generateConfirmationMessage(assigned.provider.name, intent.serviceType);
    } catch (_) {}

    actions.insert(0, confirmationMsg);

    actions.addAll([
      'Calendar updated with $slot and ${assigned.travelMinutes} min travel buffer',
      'WhatsApp/SMS confirmation queued for user and provider',
      'Receipt generated for Rs. ${quote.total}',
      'Firestore/spreadsheet booking row simulated',
    ]);

    return BookingSimulation(
      bookingId: bookingId,
      status: status,
      providerName: status == 'waitlisted'
          ? 'Waitlist'
          : assigned.provider.name,
      slot: slot,
      actions: actions,
      reminders: [
        'T-12h: user reminder with provider details',
        'T-60m: provider start-travel reminder',
        'T-15m: user ETA notification',
      ],
      receiptLines: [
        'Service: ${intent.serviceType}',
        'Provider: ${assigned.provider.name}',
        'Quoted total: Rs. ${quote.total}',
        'Payment mode: cash or wallet on completion',
      ],
      fallbackNotes: fallbackNotes,
      serviceProgress: const [
        'Provider accepted',
        'Provider en-route',
        'Arrived at location',
        'Service started',
        'Completion checklist submitted',
      ],
      completionChecklist: const [
        'Issue diagnosed',
        'Before/after photo placeholder attached',
        'Parts/labor explained',
        'Customer approves final amount',
        'Warranty note shared',
      ],
      evidencePlaceholders: const [
        'Photo evidence slot',
        'Short video slot',
        'Signed checklist slot',
      ],
      feedbackPrompts: const [
        'Rate quality',
        'Was provider on time?',
        'Was final price fair?',
        'Would you book again?',
      ],
    );
  }

  Future<DisputeResolution> _resolveDispute({
    required ProviderMatch? topProvider,
    required PriceQuote? quote,
    required String scenario,
  }) async {
    if (scenario == 'dispute') {
      final refund = quote == null
          ? 300
          : min(500, (quote.total * 0.12).round());

      final serviceType = topProvider?.provider.serviceType ?? 'General service';
      final providerName = topProvider?.provider.name ?? 'Unknown';
      final totalScore = topProvider?.totalScore.toStringAsFixed(1) ?? '0.0';
      final complaint = 'Customer disputes quality and price overrun for $serviceType with provider $providerName, score $totalScore.';
      var decision = 'Partial refund offered, provider asked for evidence, human support reviews if either party rejects.';

      try {
        decision = await _gemini.handleDispute(complaint);
      } catch (_) {}

      return DisputeResolution(
        issue:
            'Customer disputes quality and final price after service overrun.',
        decision: decision,
        escalationLevel: 'human_escalation',
        refundAmount: refund,
        providerAdjustment: -4,
        blacklistRecommended:
            topProvider != null && topProvider.provider.riskScore > 0.45,
        actions: const [
          'Freeze rating update until review closes',
          'Compare quote, receipt and evidence placeholders',
          'Offer partial refund or revisit slot',
          'Escalate to human operations if rejected',
        ],
        reputationImpact: const [
          'Recent complaint increases risk score for 7 days',
          'Repeated price disputes reduce future ranking weight',
          'Resolved complaint restores part of reliability score',
        ],
      );
    }

    return const DisputeResolution(
      issue: 'No dispute raised',
      decision: 'Auto-close after positive feedback, keep evidence for audit.',
      escalationLevel: 'self_service',
      refundAmount: 0,
      providerAdjustment: 2,
      blacklistRecommended: false,
      actions: [
        'Collect rating and checklist',
        'Update provider reputation',
        'Use feedback in future matching',
      ],
      reputationImpact: [
        'On-time completion improves reliability',
        'Positive feedback increases skill fit confidence',
      ],
    );
  }

  ProviderOptimization _optimizeProviderWorkload(
    ProviderMatch? top,
    List<ProviderMatch> ranked,
  ) {
    if (top == null) {
      return const ProviderOptimization(
        workloadSummary: 'No provider workload selected yet.',
        utilizationPercent: 0,
        demandForecast: 'Unknown demand until service/location is confirmed.',
        recommendedSlots: ['Ask user for a wider time window'],
        fairnessNotes: ['Avoid assigning jobs without provider consent.'],
      );
    }

    final provider = top.provider;
    final utilization = provider.capacityPerDay == 0
        ? 0
        : (provider.bookedJobsToday / provider.capacityPerDay * 100).round();
    final alternates = ranked
        .where(
          (match) =>
              match.provider.id != provider.id &&
              match.provider.remainingCapacity > 0,
        )
        .take(2)
        .map(
          (match) =>
              '${match.provider.name}: ${match.selectedSlot ?? match.alternateSlots.firstOrNull ?? 'next open slot'}',
        )
        .toList();

    return ProviderOptimization(
      workloadSummary:
          '${provider.name} has ${provider.remainingCapacity} of ${provider.capacityPerDay} slots left today.',
      utilizationPercent: utilization.clamp(0, 100),
      demandForecast: provider.serviceType == 'AC repair'
          ? 'High AC demand expected tomorrow morning.'
          : 'Normal local demand expected.',
      recommendedSlots: alternates.isEmpty
          ? provider.availableSlots.take(2).toList()
          : alternates,
      fairnessNotes: [
        'Ranking rewards reliability but avoids overloading one high-rated provider.',
        'Lower-ranked providers receive alternates when they have capacity and low risk.',
      ],
    );
  }

  _SlotDecision _findSlot({
    required ProviderCandidate provider,
    required ServiceIntent intent,
    required int travelMinutes,
    required String scenario,
  }) {
    final preferredSlots = provider.availableSlots.where((slot) {
      return slot.startsWith(intent.preferredDate) &&
          _slotMatchesWindow(slot, intent.preferredTimeWindow);
    }).toList();
    final alternates = provider.availableSlots
        .where((slot) => !preferredSlots.contains(slot))
        .toList();

    if (scenario == 'no_provider') {
      return _SlotDecision(null, alternates, false);
    }

    String? selected = preferredSlots.isNotEmpty ? preferredSlots.first : null;
    bool hasConflict = false;

    if (scenario == 'double_booking' && provider.id == 'ag-p-001') {
      hasConflict = true;
      selected = null;
    } else if (selected != null) {
      hasConflict = provider.bookedSlots.any(
        (booked) => _slotsConflict(booked, selected!, travelMinutes),
      );
      if (hasConflict) selected = null;
    }

    return _SlotDecision(selected, alternates, hasConflict);
  }

  bool _slotMatchesWindow(String slot, String window) {
    final hour = _slotHour(slot);
    if (hour == null) return false;
    if (window.contains('Morning')) return hour >= 8 && hour < 12;
    if (window.contains('Afternoon')) return hour >= 12 && hour < 17;
    if (window.contains('Evening')) return hour >= 17 && hour < 21;
    return true;
  }

  bool _slotsConflict(String booked, String requested, int travelMinutes) {
    final bookedDay = booked.split(' ').first;
    final requestedDay = requested.split(' ').first;
    if (bookedDay != requestedDay) return false;
    final bookedHour = _slotHour(booked);
    final requestedHour = _slotHour(requested);
    if (bookedHour == null || requestedHour == null) return false;
    final bufferHours = max(1.0, travelMinutes / 60 + 0.5);
    return (bookedHour - requestedHour).abs() < bufferHours;
  }

  double? _slotHour(String slot) {
    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(AM|PM)',
      caseSensitive: false,
    ).firstMatch(slot);
    if (match == null) return null;
    var hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    final period = (match.group(3) ?? '').toUpperCase();
    if (hour == null) return null;
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return hour + minute / 60;
  }

  double _skillFit(ProviderCandidate provider, ServiceIntent intent) {
    final text =
        '${provider.serviceType} ${provider.specializations.join(' ')} ${provider.tools.join(' ')} ${provider.certifications.join(' ')}'
            .toLowerCase();
    double fit =
        provider.serviceType.toLowerCase() == intent.serviceType.toLowerCase()
        ? 0.72
        : 0.42;
    final tokens = intent.normalizedInput.split(' ');
    for (final token in tokens) {
      if (token.length > 3 && text.contains(token)) fit += 0.025;
    }
    if (intent.complexity == 'complex' && provider.certifications.isNotEmpty) {
      fit += 0.15;
    }
    if (intent.complexity == 'basic') {
      fit += 0.08;
    }
    return fit.clamp(0.0, 1.0);
  }

  double _priceFit(ProviderCandidate provider, ServiceIntent intent) {
    final target = switch (intent.budget) {
      'low' => 1800,
      'high' => 4500,
      _ => 2800,
    };
    if (provider.baseRate <= target) return 1;
    return max(0.35, 1 - (provider.baseRate - target) / target).toDouble();
  }

  double _preferenceFit(ProviderCandidate provider, ServiceIntent intent) {
    double score = 0.78;
    if (intent.preferences.contains('budget_sensitive')) {
      score += provider.acceptsBudgetJobs ? 0.15 : -0.08;
    }
    if (intent.preferences.contains('experienced_provider')) {
      score += provider.certifications.isNotEmpty ? 0.1 : 0;
    }
    if (intent.preferences.contains('fastest_arrival')) {
      score += provider.remainingCapacity > 0 ? 0.08 : -0.1;
    }
    return score.clamp(0.0, 1.0);
  }

  String _normalize(String input) {
    final lower = input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s\-\u0600-\u06ff]'), ' ')
        .replaceAllMapped(
          RegExp(r'\b([a-i])\s+(\d{1,2})\b'),
          (match) => '${match.group(1)}-${match.group(2)}',
        );
    return lower.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  String _detectLanguage(String raw, String normalized) {
    final hasUrduScript = raw.runes.any(
      (rune) => rune >= 0x0600 && rune <= 0x06ff,
    );
    final romanUrduTokens = [
      'mujhe', 'muhe', 'mjhe',
      'chahiye', 'chahye', 'chaiye',
      'kal', 'aaj', 'parson',
      'subah', 'shaam', 'raat',
      'abhi', 'abi',
      'jaldi', 'jld',
      'zyada', 'zayda', 'zyda',
      'nahi', 'nai', 'nahin',
      'kaam', 'kam',
      'theek', 'thk',
      'kharab', 'krab',
      'wala', 'wali', 'walay',
      'kar raha', 'kar rahi',
      'budget', 'sasta',
      'bilkul', 'bht', 'bohot',
      'ghar', 'ghr',
      'paani', 'pani',
      'bijli', 'bijlee', 'bejli',
      'gaari', 'gaadi', 'gari',
      'nalkon', 'nal', 'nalon',
      'parhai', 'parhna',
      'safai', 'saaf',
    ];
    final romanHits = romanUrduTokens.where(normalized.contains).length;
    final englishHits = [
      'need', 'repair', 'service', 'tomorrow', 'morning', 'budget',
      'fix', 'broken', 'plumber', 'electrician', 'mechanic',
    ].where(normalized.contains).length;
    if (hasUrduScript && englishHits > 0) return 'Urdu + English code-switched';
    if (hasUrduScript) return 'Urdu';
    if (romanHits > 1 && englishHits > 0) {
      return 'Roman Urdu + English code-switched';
    }
    if (romanHits > 0) return 'Roman Urdu';
    if (englishHits > 0) return 'English';
    return 'Unknown';
  }

  String _detectService(String text) {
    // Roman Urdu "wala/wali" pattern: "X ka kaam karne wala" → detect X
    // Check for wala/wali patterns first (common Pakistani speech)
    final walaPatterns = <String, String>{
      'ac': 'AC repair',
      'bijli': 'Electrician',
      'bijlee': 'Electrician',
      'bejli': 'Electrician',
      'light': 'Electrician',
      'current': 'Electrician',
      'nal': 'Plumber',
      'paani': 'Plumber',
      'pani': 'Plumber',
      'pipe': 'Plumber',
      'rang': 'Painter',
      'paint': 'Painter',
      'safai': 'Cleaner',
      'saaf': 'Cleaner',
      'lakri': 'Carpenter',
      'darwaza': 'Carpenter',
      'furniture': 'Carpenter',
      'gaari': 'Mechanic',
      'gaadi': 'Mechanic',
      'gari': 'Mechanic',
      'car': 'Mechanic',
      'parhai': 'Tutor',
      'parhna': 'Tutor',
      'teacher': 'Tutor',
      'parlour': 'Beautician',
      'parlor': 'Beautician',
      'makeup': 'Beautician',
      'mehendi': 'Beautician',
      'mehndi': 'Beautician',
      'driver': 'Driver',
    };

    for (final entry in walaPatterns.entries) {
      // matches "X wala", "X wali", "X ka kaam", "X ki zaroorat"
      if (text.contains(entry.key)) return entry.value;
    }

    // Full keyword dictionary with Roman Urdu + English + Urdu script
    final serviceKeywords = <String, List<String>>{
      'AC repair': [
        'ac repair', 'air conditioner', 'aircon', 'ac service',
        'cooling', 'compressor', 'gas refill', 'gas leak',
        'split ac', 'inverter ac', 'window ac',
        'thanda nahi', 'thanda nai', 'thanda nhi',
        'ac thanda', 'garam hawa', 'garam air',
        'ac kharab', 'ac band', 'ac chal nahi',
        'ac kaam nahi', 'ac nahi chal',
        'ac theek', 'ac fix',
        'cooling kam', 'cooling nahi',
        'anda nahi kar raha',
        'ac wala', 'ac technician',
        'airconditioner', 'a.c',
        '\u0627\u06d2 \u0633\u06cc',
      ],
      'Carpenter': [
        'carpenter', 'carpnter', 'carpanter',
        'wood work', 'woodwork', 'wooden',
        'furniture repair', 'furniture fix', 'furniture theek',
        'cabinet', 'cabinet fix',
        'door repair', 'window frame', 'door fix',
        'lakri', 'lakri wala', 'lakri ka kaam',
        'darwaza', 'darwaza theek', 'darwaza fix',
        'darwaza kharab', 'darwaza nahi khul',
        'almaari', 'almari', 'wardrobe',
        'sofa repair', 'sofa fix', 'kursi fix',
        'table fix', 'table repair',
        'polishing', 'polish karna',
        'nail', 'screw', 'drilling',
        '\u0644\u06a9\u0691\u06cc',
      ],
      'Plumber': [
        'plumber', 'plumbr', 'plumbar', 'plumbur',
        'pipe leak', 'pipe fix', 'pipe repair',
        'water leak', 'pani aa raha', 'paani aa raha',
        'tap repair', 'tap fix', 'tap kharab',
        'nal', 'nalo', 'nalon', 'nalkon', 'nalkon ka',
        'pani ka masla', 'paani ka masla',
        'pani nahi', 'paani nahi', 'paani band',
        'pani band', 'water nahi', 'water band',
        'drain', 'drain block', 'nala band',
        'bathroom leak', 'bathroom pani',
        'toilet', 'toilet band', 'commode',
        'water tank', 'overhead tank',
        'motor pump', 'water pump',
        'geyser', 'geysar', 'heater',
        'sink', 'shower',
        'nal toot', 'pipe toot', 'pipe phata',
        'pani tapak', 'pani rissa',
        '\u067e\u0644\u0645\u0628\u0631',
      ],
      'Electrician': [
        'electrician', 'electrition', 'electrican', 'electric wala',
        'bijli', 'bijlee', 'bejli', 'bijli ka kaam',
        'wiring', 'wire', 'rewiring',
        'switch repair', 'switch fix', 'switch kharab',
        'breaker', 'circuit breaker',
        'short circuit', 'spark', 'sparking',
        'fan fix', 'fan repair', 'fan kharab',
        'fan install', 'fan laga',
        'bulb', 'tube light', 'light fix',
        'socket', 'plug', 'power point',
        'current nahi', 'light nahi', 'bijli nahi',
        'ups', 'inverter',
        'meter', 'electricity meter',
        'bijli wala', 'current wala',
        'load shedding masla',
        '\u0628\u062c\u0644\u06cc',
      ],
      'Tutor': [
        'tutor', 'tuter', 'tutour',
        'teacher', 'teachar',
        'tuition', 'tution',
        'parhai', 'parhna', 'parhai karwani',
        'bacchon ko parhai', 'bachon ko parhai',
        'home tutor', 'ghar mein parhai',
        'math', 'maths', 'mathematics',
        'english', 'urdu', 'science', 'physics',
        'chemistry', 'biology', 'computer',
        'matric', 'metric', 'o level', 'a level',
        'board exam', 'exam prep',
        '\u0679\u06cc\u0648\u0679\u0631',
      ],
      'Beautician': [
        'beautician', 'beauticean', 'beautician wali',
        'makeup', 'make up', 'makeup wali',
        'salon', 'saloon', 'beauty parlour',
        'parlour', 'parlor', 'parlour wali',
        'facial', 'face treatment',
        'bridal', 'bridal makeup', 'shaadi makeup',
        'mehndi', 'mehendi', 'mehandi', 'henna',
        'threading', 'waxing', 'bleach',
        'hair style', 'hairstyle', 'hair cut', 'haircut',
        'hair color', 'baal',
        'manicure', 'pedicure',
        'eyebrow', 'eye makeup',
        '\u0628\u06cc\u0648\u0679\u06cc\u0634\u06cc\u0646',
      ],
      'Driver': [
        'driver', 'drver', 'drivar',
        'car driver', 'gari driver', 'gaadi driver',
        'chauffeur', 'chaffeur',
        'pickup', 'pick up', 'drop',
        'airport pickup', 'airport drop',
        'mujhe driver chahiye', 'driver chahiye',
      ],
      'Mechanic': [
        'mechanic', 'mekanik', 'mechanik', 'mechanic wala',
        'car repair', 'car fix', 'car theek',
        'engine repair', 'engine fix', 'engine kharab',
        'brake repair', 'brakes fix', 'brake kharab',
        'oil change', 'tyre', 'tire',
        'gaari kharab', 'gaadi kharab', 'gari kharab',
        'gaari nahi chal', 'gaadi nahi chal',
        'car start nahi', 'car band',
        'puncture', 'flat tyre',
        'suspension', 'gear', 'clutch',
        'battery dead', 'battery kharab',
        'radiator', 'coolant',
        'motorcycle', 'motorbike', 'bike repair',
        'bike kharab', 'scooty',
        '\u0645\u06a9\u06cc\u0646\u06a9',
      ],
      'Painter': [
        'painter', 'paint wala', 'rang wala', 'rang dene wala',
        'wall paint', 'wall painting', 'painting',
        'whitewash', 'white wash', 'safedi',
        'rang', 'rang karna', 'rang lagana',
        'colour', 'color', 'wall colour',
        'ghar ka rang', 'kamra rang',
        'putty', 'primer',
        'exterior paint', 'interior paint',
      ],
      'Cleaner': [
        'cleaner', 'cleaning wala', 'safai wala',
        'cleaning', 'deep clean', 'deep cleaning',
        'safai', 'saaf karna', 'saaf karo',
        'jhadu', 'pochha', 'mopping',
        'ghar saaf', 'ghar ki safai',
        'sofa cleaning', 'carpet cleaning',
        'bathroom cleaning', 'kitchen cleaning',
        'dust', 'dusting',
        'move out cleaning', 'post construction',
      ],
    };

    for (final entry in serviceKeywords.entries) {
      for (final keyword in entry.value) {
        // Use simple contains for short/Roman Urdu keywords (avoids \b mismatch)
        // Use word-boundary regex only for longer English keywords to avoid false positives
        if (keyword.length <= 5 || keyword.contains(' ')) {
          if (text.contains(keyword)) return entry.key;
        } else {
          final pattern = RegExp(
            r'\b' + RegExp.escape(keyword) + r'\b',
            caseSensitive: false,
          );
          if (pattern.hasMatch(text) || text.contains(keyword)) return entry.key;
        }
      }
    }

    return 'General service';
  }

  String _detectLocation(String text) {
    final sector = RegExp(r'\b([a-i])\s*-?\s*(\d{1,2})\b').firstMatch(text);
    if (sector != null) {
      return '${sector.group(1)!.toUpperCase()}-${sector.group(2)}';
    }
    final named = <String, String>{
      'clifton': 'Clifton',
      'dha': 'DHA Karachi',
      'defence': 'DHA Karachi',
      'defenc': 'DHA Karachi',
      'gulshan': 'Gulshan',
      'nazimabad': 'Nazimabad',
      'malir': 'Malir',
      'bahria': 'Bahria Town',
      'islamabad': 'Islamabad',
      'karachi': 'Karachi',
      'lahore': 'Lahore',
      'rawalpindi': 'Rawalpindi',
      'pindi': 'Rawalpindi',
      'peshawar': 'Peshawar',
      'quetta': 'Quetta',
      'multan': 'Multan',
      'faisalabad': 'Faisalabad',
      'hyderabad': 'Hyderabad',
      'sukkur': 'Sukkur',
      'north nazimabad': 'North Nazimabad',
      'federal b area': 'Federal B Area',
      'fb area': 'Federal B Area',
      'landhi': 'Landhi',
      'korangi': 'Korangi',
      'orangi': 'Orangi',
      'baldia': 'Baldia',
      'gadap': 'Gadap',
      'surjani': 'Surjani',
      'shah faisal': 'Shah Faisal',
      'johar': 'Gulshan-e-Johar',
      'johar town': 'Johar Town Lahore',
      'model town': 'Model Town Lahore',
      'gulberg': 'Gulberg Lahore',
      'wapda town': 'Wapda Town',
      'f-10': 'F-10 Islamabad',
      'f-7': 'F-7 Islamabad',
      'e-11': 'E-11 Islamabad',
    };
    for (final entry in named.entries) {
      if (text.contains(entry.key)) return entry.value;
    }
    return 'Unknown area';
  }

  String _detectPreferredDate(String text) {
    if (_containsAny(text, ['kal', 'tomorrow', 'kal subah', 'kal shaam'])) return 'Tomorrow';
    if (_containsAny(text, ['parson', 'parso', 'day after'])) return 'Day After';
    if (_containsAny(text, ['aaj', 'today', 'abhi', 'abi', 'asap', 'urgent', 'jaldi', 'abhi chahiye', 'abhi fix'])) {
      return 'Today';
    }
    return 'ASAP';
  }

  String _detectPreferredWindow(String text) {
    if (_containsAny(text, ['subah', 'subbah', 'morning', 'saver', '9am', '10am', '11am', '9 baje', '10 baje'])) {
      return 'Morning (9AM-12PM)';
    }
    if (_containsAny(text, ['dupehar', 'dopehar', 'dopahar', 'afternoon', 'dopaher', '2pm', '3pm', '4pm', '2 baje', '3 baje'])) {
      return 'Afternoon (12PM-5PM)';
    }
    if (_containsAny(text, [
      'shaam', 'sham', 'evening', 'raat', 'night', 'raat ko',
      '6pm', '7pm', '8pm', '6 baje', '7 baje',
    ])) {
      return 'Evening (5PM-9PM)';
    }
    return 'Flexible';
  }

  String _detectUrgency(String text) {
    if (_containsAny(text, [
      'urgent', 'emergency', 'abhi', 'abi', 'jaldi', 'jld',
      'bilkul kaam nahi', 'sparking', 'shock',
      'leak ho raha', 'not working', 'kaam nahi kar raha',
      'band ho gaya', 'toot gaya', 'phat gaya',
      'bohot urgent', 'bht urgent', 'foran',
      'pani nahi', 'bijli nahi', 'light gai',
    ])) {
      return 'high';
    }
    if (_containsAny(text, ['routine', 'normal', 'jab time ho', 'waqt mile', 'koi jaldi nahi'])) return 'low';
    return 'medium';
  }

  String _detectBudget(String text) {
    if (_containsAny(text, [
      'budget', 'sasta', 'sasti', 'cheap', 'affordable',
      'kam', 'zyada nahi', 'zayda nahi', 'mehnga nahi', 'mehnga mat',
      'low price', 'thora kam', 'thodi kam', 'ziada nahi',
      'paisa kam', 'paise kam', 'rates kam',
    ])) {
      return 'low';
    }
    if (_containsAny(text, ['best', 'premium', 'high quality', 'acha wala', 'achi wali', 'top rated'])) return 'high';
    return 'medium';
  }

  String _classifyComplexity(String text, String service) {
    if (_containsAny(text, [
      'bilkul kaam nahi',
      'not working',
      'compressor',
      'short circuit',
      'burn',
      'installation',
      'gas leak',
      'engine',
      'major',
    ])) {
      return 'complex';
    }
    if (_containsAny(text, [
      'leak',
      'cooling nahi',
      'repair',
      'service',
      'wiring',
      'heater',
      'brake',
    ])) {
      return service == 'AC repair' && text.contains('service')
          ? 'intermediate'
          : 'intermediate';
    }
    return 'basic';
  }

  List<String> _extractConstraints(String text) {
    return [
      if (_containsAny(text, ['budget', 'sasta', 'cheap', 'zyada nahi']))
        'price cap',
      if (_containsAny(text, ['kal', 'tomorrow', 'subah', 'morning']))
        'time window',
      if (_containsAny(text, ['female', 'woman', 'lady'])) 'female provider',
      if (_containsAny(text, ['certified', 'experienced', 'warranty']))
        'verified experience',
    ];
  }

  List<String> _extractPreferences(String text) {
    return [
      if (_containsAny(text, ['budget', 'sasta', 'cheap', 'zyada nahi']))
        'budget_sensitive',
      if (_containsAny(text, ['urgent', 'abhi', 'jaldi'])) 'fastest_arrival',
      if (_containsAny(text, ['experienced', 'certified', 'best']))
        'experienced_provider',
    ];
  }

  _Location? _resolveLocation(String label) {
    return _knownLocations[label.toLowerCase()] ??
        _knownLocations[label.replaceAll(' ', '').toLowerCase()];
  }

  bool _containsAny(String text, List<String> tokens) {
    return tokens.any(text.contains);
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _degToRad(double degree) => degree * pi / 180;

  int _roundTo50(int value) => ((value / 50).round() * 50).toInt();

  bool _isProviderInCity(ProviderCandidate p, String city) {
    final c = city.toLowerCase().trim();
    if (c == 'all' || c == 'all cities' || c.isEmpty) return true;
    
    final loc = p.location.toLowerCase();
    if (loc.contains(c)) return true;
    
    if (c == 'karachi') {
      if (loc.contains('clifton') || 
          loc.contains('dha') || 
          loc.contains('gulshan') || 
          loc.contains('nazimabad') || 
          loc.contains('malir')) {
        return true;
      }
    }
    if (c == 'islamabad') {
      if (loc.contains('g-13') || 
          loc.contains('g-11') || 
          loc.contains('f-10') || 
          loc.contains('f-7') || 
          loc.contains('e-11') || 
          loc.contains('bahria')) {
        return true;
      }
    }
    return false;
  }

  void _addTrace(
    List<AntigravityTraceStep> trace, {
    required String phase,
    required String decision,
    required String rationale,
    required double confidence,
    required Map<String, String> inputs,
    required Map<String, String> outputs,
    String severity = 'info',
    bool geminiUsed = false,
  }) {
    trace.add(
      AntigravityTraceStep(
        phase: phase,
        decision: decision,
        rationale: rationale,
        confidence: confidence.clamp(0.0, 0.99),
        inputs: inputs,
        outputs: outputs,
        severity: severity,
        geminiUsed: geminiUsed,
      ),
    );
  }
}

class _Location {
  final double lat;
  final double lng;

  const _Location(this.lat, this.lng);
}

class _SlotDecision {
  final String? selectedSlot;
  final List<String> alternateSlots;
  final bool hasConflict;

  const _SlotDecision(this.selectedSlot, this.alternateSlots, this.hasConflict);
}

const Map<String, _Location> _knownLocations = {
  'g-13': _Location(33.6508, 72.9614),
  'g-11': _Location(33.6662, 72.9978),
  'f-10': _Location(33.6889, 73.0038),
  'f-7': _Location(33.7206, 73.0568),
  'e-11': _Location(33.6996, 72.9748),
  'islamabad': _Location(33.6844, 73.0479),
  'bahria town': _Location(33.5651, 73.1256),
  'bahriatown': _Location(33.5651, 73.1256),
  'clifton': _Location(24.8138, 67.0299),
  'dha karachi': _Location(24.8065, 67.0616),
  'dhakarachi': _Location(24.8065, 67.0616),
  'gulshan': _Location(24.9202, 67.0971),
  'nazimabad': _Location(24.9189, 67.0294),
  'malir': _Location(24.8934, 67.2163),
  'karachi': _Location(24.8607, 67.0011),
  'lahore': _Location(31.5204, 74.3587),
  'rawalpindi': _Location(33.5973, 73.0479),
  'peshawar': _Location(33.9973, 71.4879),
  'quetta': _Location(30.1798, 66.9750),
};

const List<ProviderCandidate> _mockProviders = [
  ProviderCandidate(
    id: 'ag-p-001',
    name: 'Ali CoolCare AC',
    serviceType: 'AC repair',
    location: 'G-11, Islamabad',
    lat: 33.6662,
    lng: 72.9978,
    rating: 4.8,
    reviewCount: 186,
    reviewRecencyDays: 5,
    reliabilityScore: 0.95,
    onTimeScore: 0.93,
    cancellationRate: 0.03,
    riskScore: 0.11,
    baseRate: 1400,
    capacityPerDay: 5,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: [
      'inverter ac repair',
      'gas leak',
      'compressor fault',
      'split ac',
    ],
    tools: ['gas gauge', 'vacuum pump', 'leak detector'],
    certifications: ['HVAC verified'],
    availableSlots: ['Today 5:00 PM', 'Tomorrow 10:00 AM', 'Tomorrow 12:30 PM'],
    bookedSlots: ['Tomorrow 8:00 AM'],
    recentReviewSignals: ['On time', 'Explained gas refill cost'],
  ),
  ProviderCandidate(
    id: 'ag-p-002',
    name: 'Babar QuickFix AC',
    serviceType: 'AC repair',
    location: 'G-13, Islamabad',
    lat: 33.6509,
    lng: 72.9619,
    rating: 4.3,
    reviewCount: 76,
    reviewRecencyDays: 2,
    reliabilityScore: 0.72,
    onTimeScore: 0.7,
    cancellationRate: 0.18,
    riskScore: 0.39,
    baseRate: 1050,
    capacityPerDay: 4,
    bookedJobsToday: 3,
    acceptsBudgetJobs: true,
    specializations: ['basic ac service', 'filter cleaning'],
    tools: ['basic toolkit'],
    certifications: [],
    availableSlots: ['Tomorrow 9:30 AM', 'Tomorrow 4:00 PM'],
    bookedSlots: ['Tomorrow 9:00 AM'],
    recentReviewSignals: ['Late arrival last week', 'Low price'],
  ),
  ProviderCandidate(
    id: 'ag-p-003',
    name: 'Maria HVAC Pro',
    serviceType: 'AC repair',
    location: 'F-10, Islamabad',
    lat: 33.6889,
    lng: 73.0038,
    rating: 4.9,
    reviewCount: 212,
    reviewRecencyDays: 8,
    reliabilityScore: 0.96,
    onTimeScore: 0.9,
    cancellationRate: 0.04,
    riskScore: 0.09,
    baseRate: 1900,
    capacityPerDay: 4,
    bookedJobsToday: 1,
    acceptsBudgetJobs: false,
    specializations: [
      'central ac servicing',
      'compressor replacement',
      'smart inverter diagnostics',
    ],
    tools: ['diagnostic scanner', 'vacuum pump', 'leak detector'],
    certifications: ['HVAC advanced', 'safety certified'],
    availableSlots: ['Tomorrow 11:00 AM', 'Day After 10:00 AM'],
    bookedSlots: ['Today 3:00 PM'],
    recentReviewSignals: ['Excellent diagnosis', 'Clean work'],
  ),
  ProviderCandidate(
    id: 'ag-p-004',
    name: 'Hassan Plumbing Works',
    serviceType: 'Plumber',
    location: 'G-13, Islamabad',
    lat: 33.6521,
    lng: 72.965,
    rating: 4.7,
    reviewCount: 149,
    reviewRecencyDays: 4,
    reliabilityScore: 0.91,
    onTimeScore: 0.88,
    cancellationRate: 0.06,
    riskScore: 0.13,
    baseRate: 900,
    capacityPerDay: 6,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: ['leak repair', 'water heater', 'drain blockage'],
    tools: ['pipe wrench', 'pressure tester'],
    certifications: ['verified plumber'],
    availableSlots: ['Today 6:00 PM', 'Tomorrow 9:00 AM', 'Tomorrow 2:00 PM'],
    bookedSlots: ['Tomorrow 11:00 AM'],
    recentReviewSignals: ['Clean repair'],
  ),
  ProviderCandidate(
    id: 'ag-p-005',
    name: 'Sara Electric Studio',
    serviceType: 'Electrician',
    location: 'E-11, Islamabad',
    lat: 33.7056,
    lng: 72.9694,
    rating: 4.6,
    reviewCount: 121,
    reviewRecencyDays: 6,
    reliabilityScore: 0.9,
    onTimeScore: 0.91,
    cancellationRate: 0.05,
    riskScore: 0.1,
    baseRate: 1200,
    capacityPerDay: 5,
    bookedJobsToday: 1,
    acceptsBudgetJobs: true,
    specializations: [
      'wiring installation',
      'breaker replacement',
      'short circuit',
    ],
    tools: ['multimeter', 'insulated toolkit'],
    certifications: ['electrical safety verified'],
    availableSlots: ['Today 4:00 PM', 'Tomorrow 10:00 AM', 'Tomorrow 6:00 PM'],
    bookedSlots: ['Tomorrow 1:00 PM'],
    recentReviewSignals: ['Safe wiring'],
  ),
  ProviderCandidate(
    id: 'ag-p-006',
    name: 'Mehak Home Tutor',
    serviceType: 'Tutor',
    location: 'F-7, Islamabad',
    lat: 33.7167,
    lng: 73.0667,
    rating: 4.9,
    reviewCount: 88,
    reviewRecencyDays: 3,
    reliabilityScore: 0.94,
    onTimeScore: 0.96,
    cancellationRate: 0.02,
    riskScore: 0.07,
    baseRate: 1500,
    capacityPerDay: 4,
    bookedJobsToday: 2,
    acceptsBudgetJobs: false,
    specializations: ['physics', 'math', 'board exam prep'],
    tools: ['lesson plans', 'practice tests'],
    certifications: ['STEM tutor verified'],
    availableSlots: ['Tomorrow 5:00 PM', 'Day After 4:00 PM'],
    bookedSlots: ['Tomorrow 7:00 PM'],
    recentReviewSignals: ['Improved grades'],
  ),
  ProviderCandidate(
    id: 'ag-p-007',
    name: 'Nida Beauty at Home',
    serviceType: 'Beautician',
    location: 'DHA Karachi',
    lat: 24.8065,
    lng: 67.0616,
    rating: 4.7,
    reviewCount: 134,
    reviewRecencyDays: 7,
    reliabilityScore: 0.89,
    onTimeScore: 0.87,
    cancellationRate: 0.05,
    riskScore: 0.12,
    baseRate: 2500,
    capacityPerDay: 3,
    bookedJobsToday: 1,
    acceptsBudgetJobs: false,
    specializations: ['bridal makeup', 'facial', 'mehndi'],
    tools: ['sanitized kit', 'makeup station'],
    certifications: ['beauty hygiene verified'],
    availableSlots: ['Tomorrow 2:00 PM', 'Tomorrow 6:00 PM'],
    bookedSlots: ['Today 4:00 PM'],
    recentReviewSignals: ['Hygienic kit'],
  ),
  ProviderCandidate(
    id: 'ag-p-008',
    name: 'Sana Auto Mechanic',
    serviceType: 'Mechanic',
    location: 'Clifton',
    lat: 24.8138,
    lng: 67.0299,
    rating: 4.5,
    reviewCount: 98,
    reviewRecencyDays: 4,
    reliabilityScore: 0.88,
    onTimeScore: 0.86,
    cancellationRate: 0.07,
    riskScore: 0.15,
    baseRate: 1800,
    capacityPerDay: 5,
    bookedJobsToday: 3,
    acceptsBudgetJobs: true,
    specializations: ['brake repair', 'oil change', 'engine diagnosis'],
    tools: ['scanner', 'jack', 'torque wrench'],
    certifications: ['auto diagnostics verified'],
    availableSlots: ['Today 7:00 PM', 'Tomorrow 10:00 AM'],
    bookedSlots: ['Tomorrow 1:00 PM'],
    recentReviewSignals: ['Transparent parts cost'],
  ),
  ProviderCandidate(
    id: 'ag-p-009',
    name: 'Usman Wood Works',
    serviceType: 'Carpenter',
    location: 'G-11, Islamabad',
    lat: 33.6662,
    lng: 72.9978,
    rating: 4.7,
    reviewCount: 89,
    reviewRecencyDays: 3,
    reliabilityScore: 0.91,
    onTimeScore: 0.89,
    cancellationRate: 0.04,
    riskScore: 0.12,
    baseRate: 1200,
    capacityPerDay: 4,
    bookedJobsToday: 1,
    acceptsBudgetJobs: true,
    specializations: ['furniture repair', 'door fitting', 'cabinet making', 'woodwork'],
    tools: ['drill', 'saw', 'hammer', 'measuring tape'],
    certifications: ['verified carpenter'],
    availableSlots: ['Tomorrow 10:00 AM', 'Tomorrow 2:00 PM', 'Day After 9:00 AM'],
    bookedSlots: ['Today 3:00 PM'],
    recentReviewSignals: ['Clean finish', 'On time'],
  ),
  ProviderCandidate(
    id: 'ag-p-010',
    name: 'Farhan Furniture Fix',
    serviceType: 'Carpenter',
    location: 'G-13, Islamabad',
    lat: 33.6508,
    lng: 72.9614,
    rating: 4.5,
    reviewCount: 54,
    reviewRecencyDays: 6,
    reliabilityScore: 0.85,
    onTimeScore: 0.83,
    cancellationRate: 0.07,
    riskScore: 0.18,
    baseRate: 900,
    capacityPerDay: 5,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: ['door repair', 'window frame', 'basic woodwork'],
    tools: ['basic toolkit', 'drill'],
    certifications: [],
    availableSlots: ['Tomorrow 9:30 AM', 'Tomorrow 3:00 PM'],
    bookedSlots: ['Today 5:00 PM'],
    recentReviewSignals: ['Budget friendly', 'Solid work'],
  ),
  ProviderCandidate(
    id: 'ag-p-011',
    name: 'Karachi Cool Breeze AC',
    serviceType: 'AC repair',
    location: 'Gulshan, Karachi',
    lat: 24.9202,
    lng: 67.0971,
    rating: 4.6,
    reviewCount: 92,
    reviewRecencyDays: 4,
    reliabilityScore: 0.92,
    onTimeScore: 0.90,
    cancellationRate: 0.05,
    riskScore: 0.12,
    baseRate: 1500,
    capacityPerDay: 5,
    bookedJobsToday: 1,
    acceptsBudgetJobs: true,
    specializations: ['split ac', 'gas charging', 'ac installation'],
    tools: ['manifold gauge', 'vacuum pump'],
    certifications: ['Certified AC Tech'],
    availableSlots: ['Tomorrow 11:00 AM', 'Tomorrow 3:00 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Fast cooling service'],
  ),
  ProviderCandidate(
    id: 'ag-p-012',
    name: 'Siddique Plumber Karachi',
    serviceType: 'Plumber',
    location: 'Nazimabad, Karachi',
    lat: 24.9189,
    lng: 67.0294,
    rating: 4.4,
    reviewCount: 63,
    reviewRecencyDays: 5,
    reliabilityScore: 0.86,
    onTimeScore: 0.85,
    cancellationRate: 0.08,
    riskScore: 0.17,
    baseRate: 800,
    capacityPerDay: 4,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: ['leak repair', 'pipe fitting', 'drain cleaning'],
    tools: ['wrenches', 'plunger'],
    certifications: [],
    availableSlots: ['Today 6:00 PM', 'Tomorrow 10:00 AM'],
    bookedSlots: [],
    recentReviewSignals: ['Fixed pipe leak quickly'],
  ),
  ProviderCandidate(
    id: 'ag-p-013',
    name: 'Karachi Power Electric',
    serviceType: 'Electrician',
    location: 'Malir, Karachi',
    lat: 24.8934,
    lng: 67.2163,
    rating: 4.8,
    reviewCount: 104,
    reviewRecencyDays: 2,
    reliabilityScore: 0.94,
    onTimeScore: 0.93,
    cancellationRate: 0.03,
    riskScore: 0.09,
    baseRate: 1100,
    capacityPerDay: 6,
    bookedJobsToday: 1,
    acceptsBudgetJobs: true,
    specializations: ['short circuit', 'ceiling fan installation', 'ups repair'],
    tools: ['voltage tester', 'pliers', 'screwdrivers'],
    certifications: ['Licensed Electrician'],
    availableSlots: ['Tomorrow 9:00 AM', 'Tomorrow 2:00 PM', 'Tomorrow 5:00 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Professional wiring'],
  ),
  ProviderCandidate(
    id: 'ag-p-014',
    name: 'Ayesha Karachi Academy',
    serviceType: 'Tutor',
    location: 'Clifton, Karachi',
    lat: 24.8138,
    lng: 67.0299,
    rating: 4.9,
    reviewCount: 75,
    reviewRecencyDays: 6,
    reliabilityScore: 0.95,
    onTimeScore: 0.97,
    cancellationRate: 0.01,
    riskScore: 0.05,
    baseRate: 2000,
    capacityPerDay: 3,
    bookedJobsToday: 1,
    acceptsBudgetJobs: false,
    specializations: ['chemistry', 'biology', 'O Level prep'],
    tools: ['learning models', 'slide decks'],
    certifications: ['Verified Teacher'],
    availableSlots: ['Tomorrow 4:00 PM', 'Day After 3:30 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Patient teaching style'],
  ),
  ProviderCandidate(
    id: 'ag-p-015',
    name: 'Jamil Karachi Woodworks',
    serviceType: 'Carpenter',
    location: 'DHA Karachi',
    lat: 24.8065,
    lng: 67.0616,
    rating: 4.7,
    reviewCount: 112,
    reviewRecencyDays: 3,
    reliabilityScore: 0.93,
    onTimeScore: 0.91,
    cancellationRate: 0.04,
    riskScore: 0.10,
    baseRate: 1300,
    capacityPerDay: 5,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: ['sofa repair', 'door lock replacement', 'polishing'],
    tools: ['chisel', 'hammer', 'sander'],
    certifications: ['Master Carpenter'],
    availableSlots: ['Tomorrow 10:00 AM', 'Tomorrow 4:00 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Excellent polishing work'],
  ),
  ProviderCandidate(
    id: 'ag-p-016',
    name: 'Zahra Islamabad Beauty Salon',
    serviceType: 'Beautician',
    location: 'F-7, Islamabad',
    lat: 33.7167,
    lng: 73.0667,
    rating: 4.8,
    reviewCount: 145,
    reviewRecencyDays: 4,
    reliabilityScore: 0.92,
    onTimeScore: 0.90,
    cancellationRate: 0.04,
    riskScore: 0.11,
    baseRate: 3000,
    capacityPerDay: 4,
    bookedJobsToday: 1,
    acceptsBudgetJobs: false,
    specializations: ['hair styling', 'facial threading', 'party makeup'],
    tools: ['styling kit', 'imported makeup products'],
    certifications: ['Certified Beautician'],
    availableSlots: ['Tomorrow 11:30 AM', 'Tomorrow 3:30 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Highly hygienic and friendly'],
  ),
  ProviderCandidate(
    id: 'ag-p-017',
    name: 'Tariq Islamabad Auto Experts',
    serviceType: 'Mechanic',
    location: 'G-11, Islamabad',
    lat: 33.6662,
    lng: 72.9978,
    rating: 4.6,
    reviewCount: 119,
    reviewRecencyDays: 2,
    reliabilityScore: 0.90,
    onTimeScore: 0.88,
    cancellationRate: 0.05,
    riskScore: 0.13,
    baseRate: 2000,
    capacityPerDay: 5,
    bookedJobsToday: 2,
    acceptsBudgetJobs: true,
    specializations: ['car tuning', 'suspension fix', 'brake pads replacement'],
    tools: ['obd scanner', 'hydraulic jack'],
    certifications: ['Verified Auto Mechanic'],
    availableSlots: ['Today 5:00 PM', 'Tomorrow 9:00 AM', 'Tomorrow 1:00 PM'],
    bookedSlots: [],
    recentReviewSignals: ['Accurate diagnostics, fair pricing'],
  ),
];
