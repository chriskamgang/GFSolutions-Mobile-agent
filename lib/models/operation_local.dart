import 'package:uuid/uuid.dart';

class OperationLocal {
  final int? localId;
  final String uuid;
  final String type; // DEPOSIT, WITHDRAWAL
  final double amount;
  final String clientId;
  final String clientName;
  final String accountId;
  final String accountNumber;
  final String? description;
  final String? signatureData;
  final String? otpCode;
  final String status; // PENDING, SYNCED, FAILED
  final String? serverReference;
  final String? errorMessage;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;

  OperationLocal({
    this.localId,
    String? uuid,
    required this.type,
    required this.amount,
    required this.clientId,
    required this.clientName,
    required this.accountId,
    required this.accountNumber,
    this.description,
    this.signatureData,
    this.otpCode,
    this.status = 'PENDING',
    this.serverReference,
    this.errorMessage,
    this.latitude,
    this.longitude,
    DateTime? createdAt,
  }) : uuid = uuid ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'uuid': uuid,
    'type': type,
    'amount': amount,
    'clientId': clientId,
    'clientName': clientName,
    'accountId': accountId,
    'accountNumber': accountNumber,
    'description': description,
    'signatureData': signatureData,
    'otpCode': otpCode,
    'status': status,
    'serverReference': serverReference,
    'errorMessage': errorMessage,
    'latitude': latitude,
    'longitude': longitude,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OperationLocal.fromMap(Map<String, dynamic> map) {
    return OperationLocal(
      localId: map['id'] as int?,
      uuid: map['uuid'] ?? '',
      type: map['type'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      clientId: map['clientId'] ?? '',
      clientName: map['clientName'] ?? '',
      accountId: map['accountId'] ?? '',
      accountNumber: map['accountNumber'] ?? '',
      description: map['description'] as String?,
      signatureData: map['signatureData'] as String?,
      otpCode: map['otpCode'] as String?,
      status: map['status'] ?? 'PENDING',
      serverReference: map['serverReference'] as String?,
      errorMessage: map['errorMessage'] as String?,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  OperationLocal copyWith({String? status, String? serverReference, String? errorMessage, double? latitude, double? longitude}) {
    return OperationLocal(
      localId: localId,
      uuid: uuid,
      type: type,
      amount: amount,
      clientId: clientId,
      clientName: clientName,
      accountId: accountId,
      accountNumber: accountNumber,
      description: description,
      signatureData: signatureData,
      otpCode: otpCode,
      status: status ?? this.status,
      serverReference: serverReference ?? this.serverReference,
      errorMessage: errorMessage ?? this.errorMessage,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt,
    );
  }
}
