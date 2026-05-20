class BookingModel {
  final String id;
  final String userId;
  final String providerName;
  final String service;
  final double price;
  String status;
  final DateTime date;
  final String timeSlot;
  final String bookingId;
  final DateTime createdAt;

  BookingModel({
    required this.id,
    required this.userId,
    required this.providerName,
    required this.service,
    required this.price,
    required this.status,
    required this.date,
    required this.timeSlot,
    required this.bookingId,
    required this.createdAt,
  });

  factory BookingModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return BookingModel(
      id: id,
      userId: data['userId'] ?? '',
      providerName: data['providerName'] ?? '',
      service: data['service'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
      date: (data['date'] as dynamic)?.toDate() ?? DateTime.now(),
      timeSlot: data['timeSlot'] ?? '',
      bookingId: data['bookingId'] ?? '',
      createdAt: (data['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'providerName': providerName,
      'service': service,
      'price': price,
      'status': status,
      'date': date,
      'timeSlot': timeSlot,
      'bookingId': bookingId,
      'createdAt': createdAt,
    };
  }
}
