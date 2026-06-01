import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';

class CallboxHistoryScreen extends StatefulWidget {
  const CallboxHistoryScreen({super.key});

  @override
  State<CallboxHistoryScreen> createState() => _CallboxHistoryScreenState();
}

class _CallboxHistoryScreenState extends State<CallboxHistoryScreen> {
  final _api = ApiService();
  final _fmt = NumberFormat('#,##0', 'fr_FR');
  List<dynamic> _transactions = [];
  bool _loading = true;
  int _page = 1;
  bool _hasMore = true;

  static const _typeColors = {
    'DEPOSIT': Colors.green,
    'WITHDRAWAL': Colors.orange,
    'TRANSFER': Colors.blue,
    'FLOAT_TOPUP': Colors.purple,
  };
  static const _typeLabels = {
    'DEPOSIT': 'Dépôt',
    'WITHDRAWAL': 'Retrait',
    'TRANSFER': 'Transfert',
    'FLOAT_TOPUP': 'Float rechargé',
  };
  static const _typeIcons = {
    'DEPOSIT': Icons.arrow_downward,
    'WITHDRAWAL': Icons.arrow_upward,
    'TRANSFER': Icons.swap_horiz,
    'FLOAT_TOPUP': Icons.account_balance_wallet,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (refresh) { _page = 1; _transactions = []; _hasMore = true; }
    setState(() => _loading = true);
    try {
      final res = await _api.get('/callbox/transactions', params: {'page': _page, 'limit': 20});
      final data = res.data['data'] as List;
      setState(() {
        _transactions = refresh ? data : [..._transactions, ...data];
        _hasMore = data.length == 20;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des transactions'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => _load(refresh: true))],
      ),
      body: _loading && _transactions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => _load(refresh: true),
              child: _transactions.isEmpty
                  ? const Center(child: Text('Aucune transaction', style: TextStyle(color: Colors.grey)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: _transactions.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) {
                        if (i == _transactions.length) {
                          return TextButton(
                            onPressed: () { _page++; _load(); },
                            child: const Text('Charger plus'),
                          );
                        }
                        final tx = _transactions[i];
                        final type = tx['type'] as String;
                        final color = _typeColors[type] ?? Colors.grey;
                        final label = _typeLabels[type] ?? type;
                        final icon = _typeIcons[type] ?? Icons.receipt;
                        final amount = (tx['amount'] as num).toInt();
                        final commission = (tx['callboxCommission'] as num?)?.toInt() ?? 0;
                        final date = DateTime.tryParse(tx['createdAt'] ?? '');
                        final isCredit = type == 'FLOAT_TOPUP';

                        return Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.1),
                              child: Icon(icon, color: color, size: 20),
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                Text(
                                  '${isCredit ? '+' : ''} ${_fmt.format(amount)} F',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14,
                                      color: isCredit ? Colors.green : color),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(tx['clientName'] ?? '', style: const TextStyle(fontSize: 12)),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      date != null ? DateFormat('dd/MM/yy HH:mm').format(date) : '',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                    ),
                                    if (commission > 0)
                                      Text(
                                        'Commission: ${_fmt.format(commission)} F',
                                        style: const TextStyle(fontSize: 11, color: Colors.green),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
