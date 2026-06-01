import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/cash_provider.dart';
import '../providers/sync_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final cash = context.watch<CashProvider>();
    final sync = context.watch<SyncProvider>();
    final agent = auth.agent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('GFS Agent'),
        actions: [
          Icon(
            sync.isOnline ? Icons.wifi : Icons.wifi_off,
            color: sync.isOnline ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 8),
          if (sync.pendingCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Badge(
                label: Text('${sync.pendingCount}'),
                child: IconButton(
                  icon: const Icon(Icons.sync),
                  onPressed: () => context.push('/sync'),
                ),
              ),
            ),
          PopupMenuButton(
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'logout', child: Text('Deconnexion')),
            ],
            onSelected: (v) {
              if (v == 'logout') auth.logout();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Carte agent
            _buildAgentCard(theme, agent),
            const SizedBox(height: 16),

            // Fond de caisse
            if (cash.hasOpenSession)
              _buildCashSessionCard(context, theme, cash)
            else
              _buildOpenCashCard(context, theme),
            const SizedBox(height: 16),

            // Resume du jour
            if (cash.todaySummary.isNotEmpty) ...[
              _buildTodaySummary(theme, cash),
              const SizedBox(height: 16),
            ],

            // Actions rapides
            Text('Actions', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [
                _actionCard(context, Icons.savings, 'Collecte', 'Depot client', '/collecte', Colors.green,
                    enabled: cash.hasOpenSession),
                _actionCard(context, Icons.money_off, 'Retrait', 'Retrait client', '/retrait', Colors.orange,
                    enabled: cash.hasOpenSession),
                _actionCard(context, Icons.person_add, 'Prospection', 'Nouveau client', '/prospection', Colors.blue),
                _actionCard(context, Icons.assignment, 'Enquetes', 'Formulaires terrain', '/enquetes', Colors.indigo),
                _actionCard(context, Icons.assessment, 'Rapport', 'Rapport journalier', '/rapport', Colors.purple),
                _actionCard(context, Icons.qr_code_scanner, 'Scanner QR', 'Identifier client', '/scan', Colors.cyan),
                _actionCard(context, Icons.sync, 'Synchroniser', '${sync.pendingCount} en attente', '/sync', Colors.teal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgentCard(ThemeData theme, agent) {
    final now = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: theme.primaryColor,
              child: Text(
                '${agent?.firstName?.isNotEmpty == true ? agent.firstName[0] : ''}${agent?.lastName?.isNotEmpty == true ? agent.lastName[0] : ''}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${agent?.firstName ?? ''} ${agent?.lastName ?? ''}',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  Text(now, style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOpenCashCard(BuildContext context, ThemeData theme) {
    return Card(
      color: theme.primaryColor,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.account_balance_wallet, size: 48, color: Colors.white54),
            const SizedBox(height: 12),
            const Text('Aucune session de caisse ouverte',
                style: TextStyle(color: Colors.white70, fontSize: 14)),
            const SizedBox(height: 4),
            const Text('Ouvrez votre caisse pour commencer les operations',
                style: TextStyle(color: Colors.white54, fontSize: 12), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showOpenCashDialog(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF5A623),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.lock_open),
                label: const Text('Ouvrir la caisse'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashSessionCard(BuildContext context, ThemeData theme, CashProvider cash) {
    final session = cash.currentSession!;
    final openedAt = DateFormat('HH:mm', 'fr_FR').format(session.openedAt);

    return Card(
      color: theme.primaryColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text('Caisse ouverte a $openedAt', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
                InkWell(
                  onTap: () => _showCloseCashDialog(context, cash),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white38),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text('Fermer', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Solde actuel', style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 4),
            Text(
              '${_formatAmount(session.currentBalance)} FCFA',
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(child: _cashStat('Ouverture', '${_formatAmount(session.openingBalance)} F', Colors.white70)),
                  Container(width: 1, height: 30, color: Colors.white24),
                  Expanded(child: _cashStat('Collectes (${session.depositCount})', '+${_formatAmount(session.totalDeposits)} F', Colors.greenAccent)),
                  Container(width: 1, height: 30, color: Colors.white24),
                  Expanded(child: _cashStat('Retraits (${session.withdrawalCount})', '-${_formatAmount(session.totalWithdrawals)} F', Colors.orangeAccent)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cashStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10), textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildTodaySummary(ThemeData theme, CashProvider cash) {
    final summary = cash.todaySummary;
    final depositCount = summary['depositCount'] ?? 0;
    final depositTotal = (summary['depositTotal'] as num?)?.toDouble() ?? 0;
    final withdrawalCount = summary['withdrawalCount'] ?? 0;
    final withdrawalTotal = (summary['withdrawalTotal'] as num?)?.toDouble() ?? 0;
    final pendingCount = summary['pendingCount'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resume du jour', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _summaryRow(Icons.arrow_downward, 'Depots', '$depositCount operations', '${_formatAmount(depositTotal)} F', Colors.green),
            const Divider(height: 16),
            _summaryRow(Icons.arrow_upward, 'Retraits', '$withdrawalCount operations', '${_formatAmount(withdrawalTotal)} F', Colors.orange),
            if (pendingCount > 0) ...[
              const Divider(height: 16),
              _summaryRow(Icons.hourglass_bottom, 'En attente', '$pendingCount operations', 'Non synchro', Colors.amber),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(IconData icon, String title, String subtitle, String amount, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            ],
          ),
        ),
        Text(amount, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
      ],
    );
  }

  Widget _actionCard(BuildContext context, IconData icon, String title, String subtitle, String route, Color color, {bool enabled = true}) {
    return InkWell(
      onTap: enabled
          ? () => context.push(route)
          : () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Veuillez ouvrir la caisse d\'abord'), duration: Duration(seconds: 2)),
              );
            },
      borderRadius: BorderRadius.circular(12),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.5,
        child: Card(
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(height: 8),
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey[800])),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showOpenCashDialog(BuildContext context) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Ouvrir la caisse'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Saisissez le montant avec lequel vous commencez la journee.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13)),
              const SizedBox(height: 16),
              TextFormField(
                controller: controller,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Solde d\'ouverture (FCFA)',
                  prefixIcon: Icon(Icons.account_balance_wallet),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Montant requis';
                  final amount = double.tryParse(v.replaceAll(' ', ''));
                  if (amount == null || amount < 0) return 'Montant invalide';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final amount = double.parse(controller.text.replaceAll(' ', ''));
              Navigator.pop(ctx);
              await context.read<CashProvider>().openSession(amount);
            },
            child: const Text('Ouvrir'),
          ),
        ],
      ),
    );
  }

  void _showCloseCashDialog(BuildContext context, CashProvider cash) {
    final session = cash.currentSession!;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fermer la caisse'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _closeSummaryLine('Solde ouverture', '${_formatAmount(session.openingBalance)} F'),
                  const SizedBox(height: 8),
                  _closeSummaryLine('Collectes (${session.depositCount})', '+${_formatAmount(session.totalDeposits)} F', color: Colors.green),
                  const SizedBox(height: 8),
                  _closeSummaryLine('Retraits (${session.withdrawalCount})', '-${_formatAmount(session.totalWithdrawals)} F', color: Colors.orange),
                  const Divider(height: 20),
                  _closeSummaryLine('Solde final', '${_formatAmount(session.currentBalance)} F',
                      bold: true, color: const Color(0xFF1B2A4A)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text('Total operations: ${session.totalOperations}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[600]),
            onPressed: () async {
              Navigator.pop(ctx);
              await cash.closeSession();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Caisse fermee avec succes')),
                );
              }
            },
            child: const Text('Confirmer la fermeture'),
          ),
        ],
      ),
    );
  }

  Widget _closeSummaryLine(String label, String value, {bool bold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        Text(value, style: TextStyle(
          fontSize: 13,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: color,
        )),
      ],
    );
  }

  String _formatAmount(double amount) {
    return amount.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }
}
