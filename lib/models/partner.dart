class Partner {
  final String id;
  final String name;
  final String? companyName;
  final String? city;
  final String? state;
  final String? country;
  final String? pincode;
  final String? zipCode;
  final String? email;
  final String phoneNumber;
  final String? phone;
  final String? mobile;
  final String? partnerType;
  final String status;
  final String? adminNotes;
  final String? source;
  final String? createdAt;

  Partner({
    required this.id,
    required this.name,
    this.companyName,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.zipCode,
    this.email,
    required this.phoneNumber,
    this.phone,
    this.mobile,
    this.partnerType,
    required this.status,
    this.adminNotes,
    this.source,
    this.createdAt,
  });

  factory Partner.fromJson(Map<String, dynamic> json) {
    final String rawPhone = json['phoneNumber'] ?? json['phone'] ?? json['mobile'] ?? '';
    final String rawPin = json['pincode'] ?? json['zipCode'] ?? '';

    return Partner(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? 'Unknown Partner',
      companyName: json['companyName'],
      city: json['city'],
      state: json['state'],
      country: json['country'],
      pincode: rawPin.isNotEmpty ? rawPin : null,
      zipCode: json['zipCode'] ?? (rawPin.isNotEmpty ? rawPin : null),
      email: json['email'],
      phoneNumber: rawPhone,
      phone: json['phone'],
      mobile: json['mobile'],
      partnerType: json['partnerType'],
      status: json['status'] ?? 'Pending',
      adminNotes: json['adminNotes'],
      source: json['source'],
      createdAt: json['createdAt'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'companyName': companyName,
      'city': city,
      'state': state,
      'country': country,
      'pincode': pincode,
      'zipCode': zipCode,
      'email': email,
      'phoneNumber': phoneNumber,
      'partnerType': partnerType,
      'status': status,
      'adminNotes': adminNotes,
      'source': source,
      'createdAt': createdAt,
    };
  }

  Partner copyWith({
    String? status,
    String? adminNotes,
  }) {
    return Partner(
      id: id,
      name: name,
      companyName: companyName,
      city: city,
      state: state,
      country: country,
      pincode: pincode,
      zipCode: zipCode,
      email: email,
      phoneNumber: phoneNumber,
      phone: phone,
      mobile: mobile,
      partnerType: partnerType,
      status: status ?? this.status,
      adminNotes: adminNotes ?? this.adminNotes,
      source: source,
      createdAt: createdAt,
    );
  }
}

class PartnerStats {
  final int total;
  final int todayCount;
  final int pendingCount;
  final Map<String, int> byStatus;

  PartnerStats({
    required this.total,
    required this.todayCount,
    required this.pendingCount,
    required this.byStatus,
  });

  factory PartnerStats.fromJson(Map<String, dynamic> json) {
    final Map<String, int> statusMap = {
      'Pending': 0,
      'Under Review': 0,
      'Contacted': 0,
      'Approved': 0,
      'Rejected': 0,
      'Closed': 0,
    };

    if (json['byStatus'] != null && json['byStatus'] is Map) {
      (json['byStatus'] as Map).forEach((key, value) {
        if (value is num) {
          statusMap[key.toString()] = value.toInt();
        }
      });
    }

    return PartnerStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      todayCount: (json['todayCount'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      byStatus: statusMap,
    );
  }
}
