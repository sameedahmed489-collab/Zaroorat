import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Providers ─────────────────────────────────────────────────────────────

  /// Stream all providers (real-time)
  static Stream<List<Map<String, dynamic>>> streamProviders({String? city}) {
    Query q = _db.collection('providers');
    if (city != null && city.isNotEmpty) {
      q = q.where('city', isEqualTo: city);
    }
    return q.snapshots().map(_mapProviderDocs);
  }

  static Stream<List<Map<String, dynamic>>> streamByCategory(
    String category, {
    String? city,
  }) {
    if (category.toLowerCase() == 'others') {
      return streamProviders(city: city);
    }
    final Set<String> variants = {category};
    variants.add(category.toLowerCase());
    variants.add(category.toUpperCase());

    final words = category.split(' ');
    final titleCase = words
        .map(
          (w) => w.isNotEmpty
              ? w[0].toUpperCase() + w.substring(1).toLowerCase()
              : w,
        )
        .join(' ');
    variants.add(titleCase);

    if (category.isNotEmpty) {
      variants.add(
        category[0].toUpperCase() + category.substring(1).toLowerCase(),
      );
    }

    if (category.toLowerCase().contains('ac')) {
      variants.addAll([
        'AC Repair',
        'AC repair',
        'ac repair',
        'AC Repairs',
        'AC repairs',
        'ac repairs',
        'AC Repairing',
        'ac repairing',
      ]);
    }

    final List<String> currentVariants = variants.toList();
    for (final v in currentVariants) {
      if (!v.endsWith('s')) {
        variants.add('${v}s');
      }
    }

    final categoriesToQuery = variants.take(10).toList();

    Query q = _db
        .collection('providers')
        .where('service', whereIn: categoriesToQuery);
    if (city != null && city.isNotEmpty) {
      q = q.where('city', isEqualTo: city);
    }
    return q.snapshots().map(_mapProviderDocs);
  }

  /// Search Firestore; falls back to service-specific mock when empty
  static Future<List<Map<String, dynamic>>> searchProviders(
    String query, {
    String? city,
  }) async {
    try {
      final snap = await _db.collection('providers').get();
      final q = query.toLowerCase();
      final results = _mapProviderDocs(snap).where((p) {
        final matchesService =
            p['service'].toString().toLowerCase().contains(q) ||
            p['name'].toString().toLowerCase().contains(q);
        final matchesCity =
            city == null ||
            (p['city']?.toString().toLowerCase().contains(city.toLowerCase()) ??
                false) ||
            (p['location']?.toString().toLowerCase().contains(
                  city.toLowerCase(),
                ) ??
                false);
        return matchesService && matchesCity;
      }).toList();

      return results.isNotEmpty ? results : _getMockProviders(query);
    } catch (_) {
      return _getMockProviders(query);
    }
  }

  /// Seeds Firestore once on first launch if the providers collection is empty
  static Future<void> seedProvidersIfEmpty() async {
    try {
      final snap = await _db.collection('providers').limit(1).get();
      if (snap.docs.isNotEmpty) return;
      const services = [
        'carpenter',
        'plumber',
        'electrician',
        'ac repair',
        'tutor',
        'painter',
        'mechanic',
        'beautician',
      ];
      for (final svc in services) {
        for (final p in _getMockProviders(svc)) {
          await _db.collection('providers').doc(p['id'] as String).set(p);
        }
      }
    } catch (_) {}
  }

  // ── Service-specific mock data ────────────────────────────────────────────

  static List<Map<String, dynamic>> _getMockProviders(String service) {
    final key = service.trim().toLowerCase();

    const Map<String, List<Map<String, dynamic>>> data = {
      'carpenter': [
        {
          'id': 'c1',
          'name': 'Usman Wood Works',
          'service': 'Carpenter',
          'rating': 4.7,
          'reviews': 89,
          'price': 1200,
          'experience': 7,
          'location': 'Gulshan, Karachi',
          'lat': 24.9286,
          'lng': 67.1119,
          'available': true,
          'onTimeScore': 91,
          'verified': true,
          'phone': '+923001112233',
          'city': 'Karachi',
        },
        {
          'id': 'c2',
          'name': 'Farhan Furniture Fix',
          'service': 'Carpenter',
          'rating': 4.5,
          'reviews': 54,
          'price': 900,
          'experience': 4,
          'location': 'PECHS, Karachi',
          'lat': 24.8721,
          'lng': 67.0601,
          'available': true,
          'onTimeScore': 85,
          'verified': false,
          'phone': '+923012223344',
          'city': 'Karachi',
        },
      ],
      'plumber': [
        {
          'id': 'p1',
          'name': 'Tariq Plumbing Pro',
          'service': 'Plumber',
          'rating': 4.8,
          'reviews': 112,
          'price': 800,
          'experience': 9,
          'location': 'DHA Phase 5, Karachi',
          'lat': 24.8138,
          'lng': 67.0689,
          'available': true,
          'onTimeScore': 96,
          'verified': true,
          'phone': '+923333445566',
          'city': 'Karachi',
        },
        {
          'id': 'p2',
          'name': 'Bilal Water Works',
          'service': 'Plumber',
          'rating': 4.4,
          'reviews': 67,
          'price': 600,
          'experience': 5,
          'location': 'Clifton, Karachi',
          'lat': 24.8060,
          'lng': 67.0300,
          'available': true,
          'onTimeScore': 80,
          'verified': false,
          'phone': '+923214455667',
          'city': 'Karachi',
        },
      ],
      'electrician': [
        {
          'id': 'e1',
          'name': 'Kamran Electric',
          'service': 'Electrician',
          'rating': 4.9,
          'reviews': 203,
          'price': 1000,
          'experience': 12,
          'location': 'Nazimabad, Karachi',
          'lat': 24.9100,
          'lng': 67.0350,
          'available': true,
          'onTimeScore': 97,
          'verified': true,
          'phone': '+923005566778',
          'city': 'Karachi',
        },
        {
          'id': 'e2',
          'name': 'Asif Wiring Solutions',
          'service': 'Electrician',
          'rating': 4.6,
          'reviews': 88,
          'price': 750,
          'experience': 6,
          'location': 'Federal B Area, Karachi',
          'lat': 24.9300,
          'lng': 67.0700,
          'available': false,
          'onTimeScore': 78,
          'verified': true,
          'phone': '+923136677889',
          'city': 'Karachi',
        },
      ],
      'ac repair': [
        {
          'id': 'a1',
          'name': 'Ali AC Expert',
          'service': 'AC Repair',
          'rating': 4.8,
          'reviews': 127,
          'price': 1500,
          'experience': 8,
          'location': 'Clifton, Karachi',
          'lat': 24.8138,
          'lng': 67.0151,
          'available': true,
          'onTimeScore': 95,
          'verified': true,
          'phone': '+923001234567',
          'city': 'Karachi',
        },
        {
          'id': 'a2',
          'name': 'Rehman Cool Tech',
          'service': 'AC Repair',
          'rating': 4.6,
          'reviews': 91,
          'price': 1200,
          'experience': 6,
          'location': 'Johar, Karachi',
          'lat': 24.9200,
          'lng': 67.0900,
          'available': true,
          'onTimeScore': 88,
          'verified': true,
          'phone': '+923452345678',
          'city': 'Karachi',
        },
      ],
      'tutor': [
        {
          'id': 't1',
          'name': 'Sara Academy',
          'service': 'Tutor',
          'rating': 4.9,
          'reviews': 156,
          'price': 500,
          'experience': 10,
          'location': 'Defence, Karachi',
          'lat': 24.8100,
          'lng': 67.0600,
          'available': true,
          'onTimeScore': 99,
          'verified': true,
          'phone': '+923117788990',
          'city': 'Karachi',
        },
        {
          'id': 't2',
          'name': 'Noman Math Tutor',
          'service': 'Tutor',
          'rating': 4.7,
          'reviews': 78,
          'price': 400,
          'experience': 5,
          'location': 'Gulshan, Karachi',
          'lat': 24.9286,
          'lng': 67.1119,
          'available': true,
          'onTimeScore': 93,
          'verified': false,
          'phone': '+923228899001',
          'city': 'Karachi',
        },
      ],
      'painter': [
        {
          'id': 'pa1',
          'name': 'Zubair Paint House',
          'service': 'Painter',
          'rating': 4.6,
          'reviews': 64,
          'price': 1800,
          'experience': 8,
          'location': 'North Karachi',
          'lat': 24.9700,
          'lng': 67.0600,
          'available': true,
          'onTimeScore': 87,
          'verified': true,
          'phone': '+923339900112',
          'city': 'Karachi',
        },
      ],
      'mechanic': [
        {
          'id': 'm1',
          'name': 'Hassan Auto Works',
          'service': 'Mechanic',
          'rating': 4.7,
          'reviews': 99,
          'price': 1000,
          'experience': 11,
          'location': 'Korangi, Karachi',
          'lat': 24.8300,
          'lng': 67.1300,
          'available': true,
          'onTimeScore': 90,
          'verified': true,
          'phone': '+923440011223',
          'city': 'Karachi',
        },
      ],
      'beautician': [
        {
          'id': 'b1',
          'name': 'Nadia Beauty Salon',
          'service': 'Beautician',
          'rating': 4.9,
          'reviews': 187,
          'price': 2000,
          'experience': 9,
          'location': 'Clifton, Karachi',
          'lat': 24.8060,
          'lng': 67.0300,
          'available': true,
          'onTimeScore': 98,
          'verified': true,
          'phone': '+923551122334',
          'city': 'Karachi',
        },
      ],
    };

    final List<Map<String, dynamic>> rawList;
    List<Map<String, dynamic>>? foundList;
    for (final entry in data.entries) {
      if (key.contains(entry.key) || entry.key.contains(key)) {
        foundList = entry.value;
        break;
      }
    }

    rawList =
        foundList ??
        [
          {
            'id': 'g1',
            'name': 'Zaroorat General Services',
            'service': service,
            'rating': 4.5,
            'reviews': 50,
            'price': 1000,
            'experience': 5,
            'location': 'Karachi',
            'lat': 24.8607,
            'lng': 67.0105,
            'available': true,
            'onTimeScore': 85,
            'verified': true,
            'phone': '+923000000001',
            'city': 'Karachi',
          },
        ];

    // Deep copy and apply 60% price cut (0.4 scale)
    return rawList.map((p) {
      final copy = Map<String, dynamic>.from(p);
      if (copy['price'] != null) {
        copy['price'] = ((copy['price'] as num) * 0.4).round();
      }
      _applyFallbackPhoto(copy);
      return copy;
    }).toList();
  }

  // ── Bookings ──────────────────────────────────────────────────────────────

  /// Save a new booking, returns the generated bookingId
  static Future<String> addBooking(Map<String, dynamic> data) async {
    final ref = await _db.collection('bookings').add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
    // Write bookingId back into the document if not already provided
    if (data['bookingId'] == null) {
      await ref.update({'bookingId': ref.id});
    }
    return ref.id;
  }

  /// Delete multiple bookings in a batch
  static Future<void> deleteBookings(List<String> docIds) async {
    final batch = _db.batch();
    for (final docId in docIds) {
      batch.delete(_db.collection('bookings').doc(docId));
    }
    await batch.commit();
  }

  /// Update a booking's status (e.g. 'cancelled', 'completed')
  static Future<void> updateBookingStatus(String docId, String status) async {
    await _db.collection('bookings').doc(docId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Save a star rating for a completed booking and update provider's average
  static Future<void> rateBooking({
    required String bookingId,
    String? providerId,
    required int rating,
  }) async {
    // Save rating on the booking document
    await _db.collection('bookings').doc(bookingId).update({
      'userRating': rating,
      'ratedAt': FieldValue.serverTimestamp(),
    });

    // Update provider's running average if providerId is known
    if (providerId != null && providerId.isNotEmpty) {
      final providerRef = _db.collection('providers').doc(providerId);
      await _db.runTransaction((tx) async {
        final snap = await tx.get(providerRef);
        if (!snap.exists) return;
        final data = snap.data()!;
        final oldTotal = (data['rating_total'] as num? ?? 0).toDouble();
        final reviewCount = (data['review_count'] as num? ?? 0).toInt();
        final newCount = reviewCount + 1;
        final newTotal = oldTotal + rating;
        final newAvg = double.parse((newTotal / newCount).toStringAsFixed(1));
        tx.update(providerRef, {
          'rating': newAvg,
          'rating_total': newTotal,
          'review_count': newCount,
        });
      });
    }
  }

  /// Stream bookings for a user (real-time)
  static Stream<List<Map<String, dynamic>>> streamUserBookings(String userId) {
    return _db
      .collection('bookings')
      .where('userId', isEqualTo: userId)
      .snapshots()
      .map((snap) {
        final docs = _mapDocs(snap);
        docs.sort((a, b) {
          final aTime = a['createdAt'];
          final bTime = b['createdAt'];
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          
          DateTime aDate;
          if (aTime is Timestamp) {
            aDate = aTime.toDate();
          } else if (aTime is DateTime) {
            aDate = aTime;
          } else {
            aDate = DateTime.tryParse(aTime.toString()) ?? DateTime.fromMillisecondsSinceEpoch(0);
          }

          DateTime bDate;
          if (bTime is Timestamp) {
            bDate = bTime.toDate();
          } else if (bTime is DateTime) {
            bDate = bTime;
          } else {
            bDate = DateTime.tryParse(bTime.toString()) ?? DateTime.fromMillisecondsSinceEpoch(0);
          }

          return bDate.compareTo(aDate);
        });
        return docs;
      });
  }

  /// Count total bookings for a user
  static Future<int> userBookingCount(String userId) async {
    final snap = await _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .count()
        .get();
    return snap.count ?? 0;
  }

  // ── Users ─────────────────────────────────────────────────────────────────

  /// Save or update user profile data
  static Future<void> saveUserProfile(
    String userId,
    Map<String, dynamic> data,
  ) async {
    await _db.collection('users').doc(userId).set({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Fetch user profile data
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return Map<String, dynamic>.from(doc.data() as Map);
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static List<Map<String, dynamic>> _mapDocs(dynamic snap) {
    return (snap.docs as List).map<Map<String, dynamic>>((doc) {
      final data = Map<String, dynamic>.from(doc.data() as Map);
      data['id'] = doc.id;
      _applyFallbackPhoto(data); // ensure booking cards always have an avatar URL
      return data;
    }).toList();
  }

  static List<Map<String, dynamic>> _mapProviderDocs(dynamic snap) {
    return (snap.docs as List).map<Map<String, dynamic>>((doc) {
      final data = Map<String, dynamic>.from(doc.data() as Map);
      data['id'] = doc.id;
      if (data['phone'] == null || data['phone'].toString().trim().isEmpty) {
        data['phone'] = '+92 300 0000000';
      }
      // Apply 60% price cut (0.4 scale) dynamically
      if (data['price'] != null) {
        data['price'] = ((data['price'] as num) * 0.4).round();
      }
      _applyFallbackPhoto(data);
      return data;
    }).toList();
  }

  static void _applyFallbackPhoto(Map<String, dynamic> data) {
    // If photo is present but photoUrl is not, copy photo to photoUrl first
    if ((data['photoUrl'] == null || 
         data['photoUrl'].toString().trim().isEmpty || 
         data['photoUrl'].toString().trim().toLowerCase() == 'null') &&
        data['photo'] != null && 
        data['photo'].toString().trim().isNotEmpty &&
        data['photo'].toString().trim().toLowerCase() != 'null') {
      data['photoUrl'] = data['photo'];
    }

    if (data['photoUrl'] == null || 
        data['photoUrl'].toString().trim().isEmpty || 
        data['photoUrl'].toString().trim().toLowerCase() == 'null') {
      // Support both provider docs ('name') and booking docs ('providerName')
      final name = (data['name'] ?? data['providerName'] ?? '').toString().toLowerCase();
      final isFemale = name.contains('ayesha') || 
                       name.contains('fatima') || 
                       name.contains('zara') || 
                       name.contains('hina') || 
                       name.contains('sana') || 
                       name.contains('sadia') ||
                       name.contains('maryam') ||
                       name.contains('saba') ||
                       name.contains('rabia') ||
                       name.contains('nida') ||
                       name.contains('asma') ||
                       name.contains('kiran') ||
                       name.contains('amna') ||
                       name.contains('uzma') ||
                       name.contains('farah') ||
                       name.contains('sobia') ||
                       name.contains('maria') ||
                       name.contains('zoya') ||
                       name.contains('mehak') ||
                       name.contains('mehek') ||
                       name.contains('hira') ||
                       name.contains('sara') ||
                       name.contains('seher') ||
                       name.contains('komal') ||
                       name.contains('sidra') ||
                       name.contains('fiza') ||
                       name.contains('iqra');
      
      final hash = name.hashCode.abs();
      if (isFemale) {
        final urls = [
          "https://images.unsplash.com/photo-1560750588-73207b1ef5b8?w=400",
          "https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?w=400",
        ];
        data['photoUrl'] = urls[hash % urls.length];
      } else {
        final urls = [
          "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400",
          "https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=400",
          "https://images.unsplash.com/photo-1504328345606-18bbc8c9d7d1?w=400",
          "https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=400",
          "https://images.unsplash.com/photo-1558403194-611308249627?w=400",
          "https://images.unsplash.com/photo-1521590832167-7bcbfaa6381f?w=400"
        ];
        data['photoUrl'] = urls[hash % urls.length];
      }
    }
  }
}
