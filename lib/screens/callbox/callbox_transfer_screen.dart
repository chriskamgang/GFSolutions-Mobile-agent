import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

/// Transfert P2P : le callbox scanne le QR du destinataire et envoie depuis son float
class CallboxTransferScreen extends StatefulWidget {
  const CallboxTransferScreen({super.key});

  @override
  State<CallboxTransferScreen> createState() => _CallboxTransferScreenState();
}

class _CallboxTransferScreenState extends State<CallboxTransferScreen> {
  final _api = ApiService();
  final _fmt = NumberFormat('#,##0', 'fr_FR');
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  int _step = 0;
  bool _scanning = false;
  bool _loading = false;
  Map<String, dynamic>? _dest;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupDest(String identifier) async {
    setState(() { _scanning = true; _error = null; });
    try {
      final res = await _api.get('/callbox/lookup', params: {'identifier': identifier});
      setState(() { _dest = res.data; _step = 1; _scanning = false; });
    } catch (_) {
      setState(() { _error = 'Destinataire introuvable.'; _scanning = false; });
    }
  }

  Future<void> _confirm() async {
    final amount = int.tryParse(_amountCtrl.text.replaceAll(' ', '').replaceAll('\u202f', ''));
    if (amount == null || amount < 100) {
      setState(() => _error = 'Montant invalide');
      return;
    }

    final auth = context.read<AuthProvider>();
    if ((auth.callbox?.float ?? 0) < amount) {
      setState(() => _error =
          'Float insuffisant (${_fmt.format((auth.callbox?.float ?? 0).toInt())} FCFA disponibles)');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final res = await _api.post('/callbox/transfer', data: {
        'destIdentifier': _dest!['accountNumber'] ?? _dest!['clientId'],
        'amount': amount,
        'notes': _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
      });
      if (mounted) {
        auth.updateFloat((res.data['newFloat'] as num).toDouble());
        setState(() { _result = res.data; _step = 2; });
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', '').replaceAll('DioException: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _reset() => setState(() {
    _step = 0; _dest = null; _result = null; _error = null;
    _amountCtrl.clear(); _notesCtrl.clear();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfert P2P'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_step) {
          0 => _buildScanStep(),
          1 => _buildConfirmStep(),
          2 => _buildSuccessStep(),
          _ => _buildScanStep(),
        },
      ),
    );
  }

  Widget _buildScanStep() {
    final auth = context.read<AuthProvider>();
    final float = auth.callbox?.float ?? 0;

    return Column(
      key: const ValueKey(0),
      children: [
        _progressBar(0),
        Container(
          padding: const EdgeInsets.all(16),
          color: AppColors.primary.withValues(alpha: 0.05),
          child: Column(children: [
            const Row(children: [
              Icon(Icons.qr_code_scanner, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(child: Text('Scannez le QR GFS du destinataire',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.account_balance_wallet, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('Votre float: ${_fmt.format(float.toInt())} FCFA',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ]),
        ),
        Expanded(
          child: Stack(children: [
            if (_scanning)
              const Center(child: CircularProgressIndicator())
            else
              MobileScanner(onDetect: (capture) {
                final code = capture.barcodes.firstOrNull?.rawValue;
                if (code != null && !_scanning) _lookupDest(code);
              }),
            Center(child: Container(
              width: 220, height: 220,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.primary, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            )),
            const Positioned(
              bottom: 80, left: 0, right: 0,
              child: Text('Le destinataire doit avoir un compte GFS actif',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            if (_error != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200)),
                child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Ou entrez le numéro de compte destinataire...',
                prefixIcon: Icon(Icons.search),
              ),
              onSubmitted: _lookupDest,
            ),
          ]),
        ),
      ],
    );
  }

  Widget _buildConfirmStep() {
    final auth = context.read<AuthProvider>();
    return SingleChildScrollView(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        _progressBar(1),
        const SizedBox(height: 16),
        // Destinataire
        Container(
          width: double.infinity, padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.primary, const Color(0xFF2A3F6B)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(children: [
            const Icon(Icons.person, color: Colors.white, size: 32),
            const SizedBox(height: 8),
            Text(_dest!['clientName'] ?? 'Destinataire',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
            const SizedBox(height: 4),
            Text(_dest!['accountNumber'] ?? '',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        const SizedBox(height: 16),
        // Float disponible
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200)),
          child: Row(children: [
            const Icon(Icons.account_balance_wallet, color: Colors.blue, size: 18),
            const SizedBox(width: 8),
            Text('Float disponible: ${_fmt.format((auth.callbox?.float ?? 0).toInt())} FCFA',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
        const SizedBox(height: 16),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Montant à envoyer *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 10),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  suffixText: 'FCFA', hintText: '0', border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [1000, 5000, 10000, 25000].map((v) =>
                ActionChip(label: Text('${_fmt.format(v)} F'),
                    onPressed: () => _amountCtrl.text = v.toString())).toList()),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Motif (optionnel)',
                    prefixIcon: Icon(Icons.note_outlined), border: OutlineInputBorder()),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          Container(
            padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200)),
            child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _reset, child: const Text('Annuler'))),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: ElevatedButton(
            onPressed: _loading ? null : _confirm,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: _loading
                ? const SizedBox(height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Envoyer', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          )),
        ]),
      ]),
    );
  }

  Widget _buildSuccessStep() {
    return Center(
      key: const ValueKey(2),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.check_circle, color: AppColors.primary, size: 80),
          const SizedBox(height: 16),
          const Text('Transfert effectué !', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          if (_result != null)
            Container(
              width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey.shade200)),
              child: Column(children: [
                _rLine('Réf.', _result!['reference'] ?? ''),
                _rLine('Destinataire', _result!['destName'] ?? ''),
                _rLine('Compte', _result!['destAccount'] ?? ''),
                _rLine('Montant envoyé', '${_fmt.format((_result!['amount'] as num).toInt())} FCFA'),
                if ((_result!['callboxCommission'] as num) > 0)
                  _rLine('Votre commission', '${_fmt.format((_result!['callboxCommission'] as num).toInt())} FCFA',
                      color: Colors.green),
                _rLine('Nouveau float', '${_fmt.format((_result!['newFloat'] as num).toInt())} FCFA'),
              ]),
            ),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Retour'))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.qr_code_scanner, size: 16),
              label: const Text('Nouveau transfert'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            )),
          ]),
        ]),
      ),
    );
  }

  Widget _rLine(String label, String value, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: color)),
    ]),
  );

  Widget _progressBar(int step) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(children: List.generate(3, (i) => Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2), height: 4,
        decoration: BoxDecoration(
          color: i <= step ? AppColors.primary : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ))),
  );
}
