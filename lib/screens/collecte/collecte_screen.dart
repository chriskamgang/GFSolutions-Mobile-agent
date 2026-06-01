import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../db/local_database.dart';
import '../../models/operation_local.dart';
import '../../providers/cash_provider.dart';
import '../../services/location_service.dart';
import '../../services/receipt_service.dart';
import 'client_search_widget.dart';
import 'collecte_confirm_screen.dart';

class CollecteScreen extends StatefulWidget {
  const CollecteScreen({super.key});

  @override
  State<CollecteScreen> createState() => _CollecteScreenState();
}

class _CollecteScreenState extends State<CollecteScreen> {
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

  Future<void> _confirm() async {
    if (!_formKey.currentState!.validate() || _selectedClient == null) return;

    final amount = double.parse(_amountCtrl.text.replaceAll(' ', ''));
    final client = _selectedClient!;
    final clientName = client['raisonSociale']?.toString().isNotEmpty == true
        ? client['raisonSociale']
        : '${client['firstName']} ${client['lastName']}';

    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CollecteConfirmScreen(
          clientName: clientName,
          accountNumber: client['accountNumber'] ?? '',
          amount: amount,
          description: _descCtrl.text.isNotEmpty ? _descCtrl.text : null,
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);

    try {
      final position = await LocationService().getCurrentPosition();

      final op = OperationLocal(
        type: 'DEPOSIT',
        amount: amount,
        clientId: client['id'] ?? '',
        clientName: clientName,
        accountId: client['accountId'] ?? '',
        accountNumber: client['accountNumber'] ?? '',
        description: _descCtrl.text.isNotEmpty ? _descCtrl.text : 'Collecte agent terrain',
        latitude: position?.latitude,
        longitude: position?.longitude,
      );

      final db = LocalDatabase();
      await db.insertOperation(op);
      await context.read<CashProvider>().recordOperation('DEPOSIT', amount);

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
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 56),
        title: const Text('Collecte enregistree'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _receiptLine('Client', op.clientName),
            _receiptLine('Compte', op.accountNumber),
            _receiptLine('Montant', '${_formatAmount(op.amount)} FCFA'),
            _receiptLine('Statut', 'En attente de sync'),
            if (op.latitude != null && op.longitude != null)
              _receiptLine('GPS', '${op.latitude!.toStringAsFixed(5)}, ${op.longitude!.toStringAsFixed(5)}'),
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
            child: const Text('Nouvelle collecte'),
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
      appBar: AppBar(title: const Text('Collecte (Depot)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Etape 1 : Recherche client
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
              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Montant (FCFA)',
                  prefixIcon: Icon(Icons.payments),
                  hintText: 'Ex: 50000',
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Montant requis';
                  final amount = double.tryParse(v.replaceAll(' ', ''));
                  if (amount == null || amount <= 0) return 'Montant invalide';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Montants rapides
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

              // Etape 3 : Description (optionnel)
              Text('3. Description (optionnel)', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Motif du depot',
                  prefixIcon: Icon(Icons.note),
                  hintText: 'Ex: Cotisation mensuelle',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 24),

              // Bouton confirmer
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving || _selectedClient == null ? null : _confirm,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check),
                  label: Text(_saving ? 'Enregistrement...' : 'Confirmer la collecte'),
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
