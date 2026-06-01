import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class CallboxHomeScreen extends StatefulWidget {
  const CallboxHomeScreen({super.key});

  @override
  State<CallboxHomeScreen> createState() => _CallboxHomeScreenState();
}

class _CallboxHomeScreenState extends State<CallboxHomeScreen> {
  final _api = ApiService();
  final _fmt = NumberFormat('#,##0', 'fr_FR');
  Map<String, dynamic>? _stats;
  bool _loadingStats = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    try {
      final res = await _api.get('/callbox/stats');
      setState(() => _stats = res.data);
    } catch (_) {}
    finally { if (mounted) setState(() => _loadingStats = false); }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final callbox = auth.callbox;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('GFS Callbox', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadStats),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'history') context.push('/callbox/history');
              if (v == 'logout') auth.logout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'history', child: Text('Historique')),
              PopupMenuItem(value: 'logout', child: Text('Déconnexion')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header orange
              Container(
                color: AppColors.accent,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.store, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(callbox?.displayName ?? 'Callbox',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(callbox?.callboxNumber ?? '',
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
                    const SizedBox(height: 20),
                    // Float card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Solde Float', style: TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 6),
                        Text(
                          '${_fmt.format((callbox?.float ?? 0).toInt())} FCFA',
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                        ),
                        if (callbox != null && callbox.float < 5000)
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.red.shade600,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text('Float faible — contactez votre agence',
                                style: TextStyle(color: Colors.white, fontSize: 11)),
                          ),
                      ]),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats du jour
                    if (_stats != null) ...[
                      Row(children: [
                        Expanded(child: _statCard(
                          'Transactions aujourd\'hui',
                          '${_stats!['today']['count']}',
                          Icons.receipt_long,
                          Colors.blue,
                        )),
                        const SizedBox(width: 12),
                        Expanded(child: _statCard(
                          'Commissions gagnées',
                          '${_fmt.format((_stats!['today']['commissions'] as num).toInt())} F',
                          Icons.trending_up,
                          Colors.green,
                        )),
                      ]),
                      const SizedBox(height: 16),
                    ],

                    // Actions principales
                    const Text('Services', style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primary)),
                    const SizedBox(height: 12),

                    _actionCard(
                      icon: Icons.arrow_downward,
                      color: Colors.green,
                      title: 'Dépôt',
                      subtitle: 'Recharger le compte d\'un client',
                      onTap: () => context.push('/callbox/deposit'),
                    ),
                    const SizedBox(height: 10),
                    _actionCard(
                      icon: Icons.arrow_upward,
                      color: Colors.orange,
                      title: 'Retrait',
                      subtitle: 'Retrait espèces depuis un compte client',
                      onTap: () => context.push('/callbox/withdrawal'),
                    ),
                    const SizedBox(height: 10),
                    _actionCard(
                      icon: Icons.qr_code_scanner,
                      color: AppColors.primary,
                      title: 'Transfert P2P',
                      subtitle: 'Envoyer de l\'argent via QR Code',
                      onTap: () => context.push('/callbox/transfer'),
                    ),
                    const SizedBox(height: 20),

                    // Commissions totales
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.account_balance_wallet, color: Colors.green.shade700, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Total commissions cumulées',
                              style: TextStyle(fontSize: 12, color: Colors.grey)),
                          Text(
                            '${_fmt.format((callbox?.commissionsEarned ?? 0).toInt())} FCFA',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                color: Colors.green.shade700),
                          ),
                        ]),
                      ]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ]),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          )),
          const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
        ]),
      ),
    );
  }
}
