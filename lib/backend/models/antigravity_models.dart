class ServiceIntent {
  final String rawInput;
  final String normalizedInput;
  final String detectedLanguage;
  final String serviceType;
  final String location;
  final String urgency;
  final String preferredDate;
  final String preferredTimeWindow;
  final String budget;
  final String complexity;
  final double confidence;
  final List<String> constraints;
  final List<String> preferences;
  final List<String> confirmationQuestions;

  const ServiceIntent({
    required this.rawInput,
    required this.normalizedInput,
    required this.detectedLanguage,
    required this.serviceType,
    required this.location,
    required this.urgency,
    required this.preferredDate,
    required this.preferredTimeWindow,
    required this.budget,
    required this.complexity,
    required this.confidence,
    required this.constraints,
    required this.preferences,
    required this.confirmationQuestions,
  });

  bool get needsConfirmation =>
      confidence < 0.62 || confirmationQuestions.isNotEmpty;
}

class ProviderCandidate {
  final String id;
  final String name;
  final String serviceType;
  final String location;
  final double lat;
  final double lng;
  final double rating;
  final int reviewCount;
  final int reviewRecencyDays;
  final double reliabilityScore;
  final double onTimeScore;
  final double cancellationRate;
  final double riskScore;
  final int baseRate;
  final int capacityPerDay;
  final int bookedJobsToday;
  final bool acceptsBudgetJobs;
  final List<String> specializations;
  final List<String> tools;
  final List<String> certifications;
  final List<String> availableSlots;
  final List<String> bookedSlots;
  final List<String> recentReviewSignals;

  const ProviderCandidate({
    required this.id,
    required this.name,
    required this.serviceType,
    required this.location,
    required this.lat,
    required this.lng,
    required this.rating,
    required this.reviewCount,
    required this.reviewRecencyDays,
    required this.reliabilityScore,
    required this.onTimeScore,
    required this.cancellationRate,
    required this.riskScore,
    required this.baseRate,
    required this.capacityPerDay,
    required this.bookedJobsToday,
    required this.acceptsBudgetJobs,
    required this.specializations,
    required this.tools,
    required this.certifications,
    required this.availableSlots,
    required this.bookedSlots,
    required this.recentReviewSignals,
  });

  int get remainingCapacity => capacityPerDay - bookedJobsToday;
}

class ProviderMatch {
  final ProviderCandidate provider;
  final double totalScore;
  final double distanceKm;
  final int travelMinutes;
  final String? selectedSlot;
  final List<String> alternateSlots;
  final Map<String, double> factorScores;
  final List<String> rationale;
  final List<String> riskFlags;
  final bool hasSchedulingConflict;

  const ProviderMatch({
    required this.provider,
    required this.totalScore,
    required this.distanceKm,
    required this.travelMinutes,
    required this.selectedSlot,
    required this.alternateSlots,
    required this.factorScores,
    required this.rationale,
    required this.riskFlags,
    required this.hasSchedulingConflict,
  });

  bool get canBookRequestedWindow =>
      selectedSlot != null && !hasSchedulingConflict;
}

class PriceQuote {
  final int providerBaseRate;
  final int visitFee;
  final int complexityFee;
  final int distanceFee;
  final int urgencyFee;
  final int demandFee;
  final int surgeFee;
  final int platformFee;
  final int loyaltyDiscount;
  final int budgetAdjustment;
  final int total;
  final List<String> fairnessNotes;

  const PriceQuote({
    required this.providerBaseRate,
    required this.visitFee,
    required this.complexityFee,
    required this.distanceFee,
    required this.urgencyFee,
    required this.demandFee,
    required this.surgeFee,
    required this.platformFee,
    required this.loyaltyDiscount,
    required this.budgetAdjustment,
    required this.total,
    required this.fairnessNotes,
  });

  Map<String, int> get lineItems => {
    'Provider base rate': providerBaseRate,
    'Visit fee': visitFee,
    'Complexity': complexityFee,
    'Distance': distanceFee,
    'Urgency': urgencyFee,
    'Demand': demandFee,
    'Surge': surgeFee,
    'Platform': platformFee,
    'Loyalty discount': -loyaltyDiscount,
    'Budget adjustment': -budgetAdjustment,
  };
}

class BookingSimulation {
  final String bookingId;
  final String status;
  final String providerName;
  final String slot;
  final List<String> actions;
  final List<String> reminders;
  final List<String> receiptLines;
  final List<String> fallbackNotes;
  final List<String> serviceProgress;
  final List<String> completionChecklist;
  final List<String> evidencePlaceholders;
  final List<String> feedbackPrompts;

  const BookingSimulation({
    required this.bookingId,
    required this.status,
    required this.providerName,
    required this.slot,
    required this.actions,
    required this.reminders,
    required this.receiptLines,
    required this.fallbackNotes,
    required this.serviceProgress,
    required this.completionChecklist,
    required this.evidencePlaceholders,
    required this.feedbackPrompts,
  });
}

class DisputeResolution {
  final String issue;
  final String decision;
  final String escalationLevel;
  final int refundAmount;
  final int providerAdjustment;
  final bool blacklistRecommended;
  final List<String> actions;
  final List<String> reputationImpact;

  const DisputeResolution({
    required this.issue,
    required this.decision,
    required this.escalationLevel,
    required this.refundAmount,
    required this.providerAdjustment,
    required this.blacklistRecommended,
    required this.actions,
    required this.reputationImpact,
  });
}

class ProviderOptimization {
  final String workloadSummary;
  final int utilizationPercent;
  final String demandForecast;
  final List<String> recommendedSlots;
  final List<String> fairnessNotes;

  const ProviderOptimization({
    required this.workloadSummary,
    required this.utilizationPercent,
    required this.demandForecast,
    required this.recommendedSlots,
    required this.fairnessNotes,
  });
}

class AntigravityTraceStep {
  final String phase;
  final String decision;
  final String rationale;
  final double confidence;
  final Map<String, String> inputs;
  final Map<String, String> outputs;
  final String severity;
  final bool geminiUsed;

  const AntigravityTraceStep({
    required this.phase,
    required this.decision,
    required this.rationale,
    required this.confidence,
    required this.inputs,
    required this.outputs,
    this.severity = 'info',
    this.geminiUsed = false,
  });
}

class AntigravityWorkflowResult {
  final String scenario;
  final ServiceIntent intent;
  final List<ProviderMatch> rankedProviders;
  final PriceQuote? quote;
  final BookingSimulation booking;
  final DisputeResolution dispute;
  final ProviderOptimization optimization;
  final List<AntigravityTraceStep> trace;
  final List<String> fallbackMessages;

  const AntigravityWorkflowResult({
    required this.scenario,
    required this.intent,
    required this.rankedProviders,
    required this.quote,
    required this.booking,
    required this.dispute,
    required this.optimization,
    required this.trace,
    required this.fallbackMessages,
  });

  ProviderMatch? get topProvider =>
      rankedProviders.isEmpty ? null : rankedProviders.first;
}
