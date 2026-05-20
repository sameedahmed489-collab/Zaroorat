class ProviderModel {
  final String id;
  final String name;
  final String service;
  final String location;
  final double rating;
  final double price;
  final bool available;
  final double cancelRate;
  final double lat;
  final double lng;
  final String experience;
  final double onTimeScore;
  final String specialization;
  double? aiScore;
  String? rankingReason;
  String? aiDistance;

  ProviderModel({
    required this.id,
    required this.name,
    required this.service,
    required this.location,
    required this.rating,
    required this.price,
    required this.available,
    required this.cancelRate,
    required this.lat,
    required this.lng,
    required this.experience,
    required this.onTimeScore,
    required this.specialization,
    this.aiScore,
    this.rankingReason,
    this.aiDistance,
  });

  factory ProviderModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return ProviderModel(
      id: id,
      name: data['name'] ?? '',
      service: data['service'] ?? '',
      location: data['location'] ?? '',
      rating: (data['rating'] ?? 0).toDouble(),
      price: (data['price'] ?? 0).toDouble(),
      available: data['available'] ?? false,
      cancelRate: (data['cancelRate'] ?? 0).toDouble(),
      lat: (data['lat'] ?? 0).toDouble(),
      lng: (data['lng'] ?? 0).toDouble(),
      experience: data['experience'] ?? '',
      onTimeScore: (data['onTimeScore'] ?? 0).toDouble(),
      specialization: data['specialization'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'service': service,
      'location': location,
      'rating': rating,
      'price': price,
      'available': available,
      'cancelRate': cancelRate,
      'lat': lat,
      'lng': lng,
      'experience': experience,
      'onTimeScore': onTimeScore,
      'specialization': specialization,
    };
  }
}
