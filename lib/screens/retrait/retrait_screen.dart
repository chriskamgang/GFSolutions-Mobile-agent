import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../db/local_database.dart';
import '../../models/operation_local.dart';
import '../../providers/cash_provider.dart';
import '../../services/receipt_service.dart';
import '../collecte/client_search_widget.dart';
import 'retrait_confirm_screen.dart';

class RetraitScreen extends StatefulWidget {
  const RetraitScreen({super.key});

  @override
  State<RetraitScreen> createState() => _RetraitScreenState();
}

class _RetraitScreenState extends State<RetraitScreen> {
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Map<String, dynamic>? _selectedClient;
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  double get _clientBalance =>
      (_selectedClient?['accountBalance'] as num?)?.toDouble() ?? 0;

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate() || _selectedClient == null) return;

    final amount = double.parse(_amountCtrl.text.replaceAll(' ', ''));

    // Verification solde
    if (amount > _clientBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Solde insuffisant. Disponible: ${_formatAmount(_clientBalance)} FCFA'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final client = _selectedClient!;
    final clientName = client['raisonSociale']?.toString().isNotEmpty == true
        ? client['raisonSociale']
        : '${client['firstName']} ${client['lastName']}';

    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => RetraitConfirmScreen(
          clientName: clientName,
          clientPhone: client['phone'] ?? '',
          accountNumber: client['accountNumber'] ?? '',
          amount: amount,
          balance: _clientBalance,
          description: _descCtrl.text.isNotEmpty ? _descCtrl.text : null,
        ),
      ),
    );

    if (result == null || result['confirmed'] != true || !mounted) return;

    setState(() => _saving = true);

    try {
      final op = OperationLocal(
        type: 'WITHDRAWAL',
        amount: amount,
        clientId: client['id'] ?? '',
        clientName: clientName,
        accountId: client['accountId'] ?? '',
        accountNumber: client['accountNumber'] ?? '',
        description: _descCtrl.text.isNotEmpty ? _descCtrl.text : 'Retrait agent terrain',
        otpCode: result['otpCode'] as String?,
      );

      final db = LocalDatabase();
      await db.insertOperation(op);
      await context.read<CashProvider>().recordOperation('WITHDRAWAL', amount);

      if (mounted) {
        _showReceipt(op);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showReceipt(OperationLocal op) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.orange, size: 56),
        title: const Text('Retrait enregistre'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _receiptLine('Client', op.clientName),
            _receiptLine('Compte', op.accountNumber),
            _receiptLine('Montant', '${_formatAmount(op.amount)} FCFA'),
            _receiptLine('Statut', 'En attente de sync'),
            const SizedBox(height: 8),
            Text('Ref: ${op.uuid.substring(0, 8)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => ReceiptService.shareReceipt(op),
            icon: const Icon(Icons.share),
            label: const Text('Partager PDF'),
          ),
          TextButton.icon(
            onPressed: () => ReceiptService.printReceipt(op),
            icon: const Icon(Icons.print),
            label: const Text('Imprimer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _reset();
            },
            child: const Text('Nouveau retrait'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('Retour accueil'),
          ),
        ],
      ),
    );
  }

  Widget _receiptLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), textAlign: TextAlign.end)),
        ],
      ),
    );
  }

  void _reset() {
    setState(() {
      _selectedClient = null;
      _amountCtrl.clear();
      _descCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Retrait')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Etape 1 : Client
              Text('1. Client', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ClientSearchWidget(
                onClientSelected: (client) {
                  setState(() {
                    _selectedClient = client.isEmpty ? null : client;
                  });
                },
                selectedClient: _selectedClient,
              ),
              const SizedBox(height: 20),

              // Etape 2 : Montant
              Text('2. Montant', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (_selectedClient != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text('Solde disponible: ', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                      Text('${_formatAmount(_clientBalance)} FCFA',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                ),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant (FCFA)',
                  prefixIcon: Icon(Icons.payments),
                  hintText: 'Ex: 25000',
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Montant requis';
                  final amount = double.tryParse(v.replaceAll(' ', ''));
                  if (amount == null || amount <= 0) return 'Montant invalide';
                  if (_selectedClient != null && amount > _clientBalance) {
                    return 'Solde insuffisant (${_formatAmount(_clientBalance)} F disponible)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [5000, 10000, 25000, 50000, 100000].map((m) {
                  return ActionChip(
                    label: Text('${_formatAmount(m.toDouble())} F'),
                    onPressed: () => _amountCtrl.text = m.toString(),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Etape 3 : Description
              Text('3. Motif (optionnel)', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Motif du retrait',
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Ex: Retrait personnel',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // Avertissement
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.orange[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Un code OTP sera demande au client pour valider le retrait.',
                        style: TextStyle(fontSize: 12, color: Colors.orange[900]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Bouton
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving || _selectedClient == null ? null : _confirm,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[700]),
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.money_off),
                  label: Text(_saving ? 'Enregistrement...' : 'Proceder au retrait'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    return amount.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }
}
