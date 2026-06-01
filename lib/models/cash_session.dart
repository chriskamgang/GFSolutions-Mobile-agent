class CashSession {
  final int? localId;
  final double openingBalance;
  final double totalDeposits;
  final double totalWithdrawals;
  final int depositCount;
  final int withdrawalCount;
  final String status; // OPEN, CLOSED
  final DateTime openedAt;
  final DateTime? closedAt;

  CashSession({
    this.localId,
    required this.openingBalance,
    this.totalDeposits = 0,
    this.totalWithdrawals = 0,
    this.depositCount = 0,
    this.withdrawalCount = 0,
    this.status = 'OPEN',
    DateTime? openedAt,
    this.closedAt,
  }) : openedAt = openedAt ?? DateTime.now();

  double get currentBalance => openingBalance + totalDeposits - totalWithdrawals;
  int get totalOperations => depositCount + withdrawalCount;

  Map<String, dynamic> toMap() => {
    'openingBalance': openingBalance,
    'totalDeposits': totalDeposits,
    'totalWithdrawals': totalWithdrawals,
    'depositCount': depositCount,
    'withdrawalCount': withdrawalCount,
    'status': status,
    'openedAt': openedAt.toIso8601String(),
    'closedAt': closedAt?.toIso8601String(),
  };

  factory CashSession.fromMap(Map<String, dynamic> map) {
    return CashSession(
      localId: map['id'] as int?,
      openingBalance: (map['openingBalance'] as num?)?.toDouble() ?? 0,
      totalDeposits: (map['totalDeposits'] as num?)?.toDouble() ?? 0,
      totalWithdrawals: (map['totalWithdrawals'] as num?)?.toDouble() ?? 0,
      depositCount: map['depositCount'] as int? ?? 0,
      withdrawalCount: map['withdrawalCount'] as int? ?? 0,
      status: map['status'] ?? 'OPEN',
      openedAt: DateTime.tryParse(map['openedAt'] ?? '') ?? DateTime.now(),
      closedAt: map['closedAt'] != null ? DateTime.tryParse(map['closedAt']) : null,
    );
  }
}
