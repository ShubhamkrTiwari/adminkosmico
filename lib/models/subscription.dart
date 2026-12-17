class Subscription {
  final String id;
  final String name;
  final double price;
  final int duration;
  final String durationType;
  final String? description;
  final List<String> features;
  final bool isActive;
  final bool popular;
  final int? maxOrders;
  final double discountPercentage;
  final DateTime? createdAt;

  Subscription({
    required this.id,
    required this.name,
    required this.price,
    required this.duration,
    this.durationType = 'months',
    this.description,
    this.features = const [],
    this.isActive = true,
    this.popular = false,
    this.maxOrders,
    this.discountPercentage = 0,
    this.createdAt,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) {
    return Subscription(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      duration: (json['duration'] as num?)?.toInt() ?? 1,
      durationType: json['durationType']?.toString() ?? 'months',
      description: json['description']?.toString(),
      features: json['features'] != null 
          ? (json['features'] as List).map((e) => e.toString()).toList() 
          : [],
      isActive: json['isActive'] ?? true,
      popular: json['popular'] ?? false,
      maxOrders: (json['maxOrders'] as num?)?.toInt(),
      discountPercentage: (json['discountPercentage'] as num?)?.toDouble() ?? 0.0,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'price': price,
      'duration': duration,
      'durationType': durationType,
      'description': description,
      'features': features,
      'isActive': isActive,
      'popular': popular,
      'maxOrders': maxOrders,
      'discountPercentage': discountPercentage,
    };
  }

  String get durationText {
    if (duration == 1) {
      return '1 ${durationType.substring(0, durationType.length - 1)}';
    }
    return '$duration $durationType';
  }
}
