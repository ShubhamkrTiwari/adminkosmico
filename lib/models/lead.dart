class Lead {
  final String id;
  final String name;
  final String phoneNumber;
  final String? mobile;
  final String? createdAt;

  Lead({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.mobile,
    this.createdAt,
  });

  factory Lead.fromJson(Map<String, dynamic> json) {
    return Lead(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? 'Unknown Lead',
      phoneNumber: json['phoneNumber'] ?? json['mobile'] ?? '',
      mobile: json['mobile'],
      createdAt: json['createdAt'],
    );
  }
}
