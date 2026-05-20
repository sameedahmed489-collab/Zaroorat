class UserModel {
  final String id;
  String name;
  String phone;
  String email;
  String location;
  int totalBookings;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.location,
    required this.totalBookings,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    return UserModel(
      id: id,
      name: data['name'] ?? 'User',
      phone: data['phone'] ?? '',
      email: data['email'] ?? '',
      location: data['location'] ?? '',
      totalBookings: data['totalBookings'] ?? 0,
      createdAt: (data['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'email': email,
      'location': location,
      'totalBookings': totalBookings,
      'createdAt': createdAt,
    };
  }
}
