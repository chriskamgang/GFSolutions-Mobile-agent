class ClientLocal {
  final int? localId;
  final String? serverId;
  final String? clientNumber;
  final String firstName;
  final String lastName;
  final String phone;
  final String? city;
  final String? region;
  final String? address;
  final String? idDocumentType;
  final String? idDocumentNumber;
  final String? photoPath;
  final String? idDocumentPhotoPath;
  final String? signaturePath;
  final double? latitude;
  final double? longitude;
  final String status; // SYNCED, PENDING
  final DateTime createdAt;

  ClientLocal({
    this.localId,
    this.serverId,
    this.clientNumber,
    required this.firstName,
    required this.lastName,
    required this.phone,
    this.city,
    this.region,
    this.address,
    this.idDocumentType,
    this.idDocumentNumber,
    this.photoPath,
    this.idDocumentPhotoPath,
    this.signaturePath,
    this.latitude,
    this.longitude,
    this.status = 'PENDING',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  String get fullName => '$firstName $lastName';

  Map<String, dynamic> toMap() => {
    'serverId': serverId,
    'clientNumber': clientNumber,
    'firstName': firstName,
    'lastName': lastName,
    'phone': phone,
    'city': city,
    'region': region,
    'address': address,
    'idDocumentType': idDocumentType,
    'idDocumentNumber': idDocumentNumber,
    'photoPath': photoPath,
    'idDocumentPhotoPath': idDocumentPhotoPath,
    'signaturePath': signaturePath,
    'latitude': latitude,
    'longitude': longitude,
    'status': status,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ClientLocal.fromMap(Map<String, dynamic> map) {
    return ClientLocal(
      localId: map['id'] as int?,
      serverId: map['serverId'] as String?,
      clientNumber: map['clientNumber'] as String?,
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      phone: map['phone'] ?? '',
      city: map['city'] as String?,
      region: map['region'] as String?,
      address: map['address'] as String?,
      idDocumentType: map['idDocumentType'] as String?,
      idDocumentNumber: map['idDocumentNumber'] as String?,
      photoPath: map['photoPath'] as String?,
      idDocumentPhotoPath: map['idDocumentPhotoPath'] as String?,
      signaturePath: map['signaturePath'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      status: map['status'] ?? 'PENDING',
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}
