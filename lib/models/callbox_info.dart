class CallboxInfo {
  final String id;
  final String callboxNumber;
  final String ownerName;
  final String? businessName;
  final String phone;
  final String? agency;
  final String agencyId;
  final double float;
  final double commissionsEarned;
  final String status;

  CallboxInfo({
    required this.id,
    required this.callboxNumber,
    required this.ownerName,
    this.businessName,
    required this.phone,
    this.agency,
    required this.agencyId,
    required this.float,
    required this.commissionsEarned,
    required this.status,
  });

  String get displayName => businessName?.isNotEmpty == true ? businessName! : ownerName;

  factory CallboxInfo.fromJson(Map<String, dynamic> json) {
    return CallboxInfo(
      id: json['id'] ?? '',
      callboxNumber: json['callboxNumber'] ?? '',
      ownerName: json['ownerName'] ?? '',
      businessName: json['businessName'],
      phone: json['phone'] ?? '',
      agency: json['agency'],
      agencyId: json['agencyId'] ?? '',
      float: (json['float'] as num?)?.toDouble() ?? 0,
      commissionsEarned: (json['commissionsEarned'] as num?)?.toDouble() ?? 0,
      status: json['status'] ?? 'APPROVED',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'callboxNumber': callboxNumber,
    'ownerName': ownerName,
    'businessName': businessName,
    'phone': phone,
    'agency': agency,
    'agencyId': agencyId,
    'float': float,
    'commissionsEarned': commissionsEarned,
    'status': status,
  };
}
