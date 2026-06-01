import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class CallboxDepositScreen extends StatefulWidget {
  const CallboxDepositScreen({super.key});

  @override
  State<CallboxDepositScreen> createState() => _CallboxDepositScreenState();
}

class _CallboxDepositScreenState extends State<CallboxDepositScreen> {
  final _api = ApiService();
  final _fmt = NumberFormat('#,##0', 'fr_FR');
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // État
  int _step = 0; // 0=scan, 1=confirm, 2=success
  bool _scanning = false;
  bool _loading = false;
  Map<String, dynamic>? _client;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _lookupClient(String identifier) async {
    setState(() { _scanning = true; _error = null; });
    try {
      final res = await _api.get('/callbox/lookup', params: {'identifier': identifier});
      setState(() {
        _client = res.data;
        _step = 1;
        _scanning = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Client introuvable. Vérifiez le QR code.';
        _scanning = false;
      });
    }
  }

  Future<void> _confirm() async {
    final amount = int.tryParse(_amountCtrl.text.replaceAll(' ', '').replaceAll('\u202f', ''));
    if (amount == null || amount < 500) {
      setState(() => _error = 'Montant minimum 500 FCFA');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final res = await _api.post('/callbox/deposit', data: {
        'identifier': _client!['accountNumber'] ?? _client!['clientId'],
        'amount': amount,
        'notes': _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
      });
      if (mounted) {
        context.read<AuthProvider>().updateFloat((res.data['newFloat'] as num).toDouble());
        setState(() { _result = res.data; _step = 2; });
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', '').replaceAll('DioException: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _reset() {
    setState(() {
      _step = 0;
      _client = null;
      _result = null;
      _error = null;
      _amountCtrl.clear();
      _notesCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dépôt Client'),
        backgroundColor: Colors.green,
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

  // ===== ÉTAPE 0 : SCAN =====
  Widget _buildScanStep() {
    return Column(
      key: const ValueKey(0),
      children: [
        // Barre de progression
        _progressBar(0),

        Expanded(
          child: Column(children: [
            // Instructions
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.green.shade50,
              child: Row(children: [
                const Icon(Icons.qr_code_scanner, color: Colors.green),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Scannez le QR code GFS du client ou entrez son numéro de compte',
                      style: TextStyle(fontSize: 13)),
                ),
              ]),
            ),

            // Scanner
            Expanded(
              child: Stack(children: [
                if (_scanning)
                  const Center(child: CircularProgressIndicator())
                else
                  MobileScanner(
                    onDetect: (capture) {
                      final code = capture.barcodes.firstOrNull?.rawValue;
                      if (code != null && !_scanning) _lookupClient(code);
                    },
                  ),
                // Cadre
                Center(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.green, width: 3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ]),
            ),

            // Saisie manuelle
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Ou entrez le numéro de compte...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () {
                        // handled by search controller
                      },
                    ),
                  ),
                  onSubmitted: _lookupClient,
                ),
              ]),
            ),
          ]),
        ),
      ],
    );
  }

  // ===== ÉTAPE 1 : CONFIRMATION =====
  Widget _buildConfirmStep() {
    return SingleChildScrollView(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        _progressBar(1),
        const SizedBox(height: 16),

        // Carte client
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.green.shade200),
          ),
          child: Column(children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 36),
            const SizedBox(height: 8),
            Text(_client!['clientName'] ?? 'Client',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 4),
            Text(_client!['accountNumber'] ?? '',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            Text('Solde: ${_fmt.format((_client!['balance'] as num).toInt())} FCFA',
                style: const TextStyle(fontSize: 13, color: Colors.grey)),
          ]),
        ),
        const SizedBox(height: 20),

        // Montant
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Montant à déposer *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 10),
              TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  suffixText: 'FCFA',
                  hintText: '0',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              // Raccourcis montants
              Wrap(spacing: 8, children: [5000, 10000, 25000, 50000].map((v) =>
                ActionChip(
                  label: Text('${_fmt.format(v)} F'),
                  onPressed: () => _amountCtrl.text = v.toString(),
                ),
              ).toList()),
              const SizedBox(height: 12),
              TextField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (optionnel)',
                  prefixIcon: Icon(Icons.note_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        if (_error != null)
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ),

        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _reset,
              child: const Text('Annuler'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _loading ? null : _confirm,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: _loading
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Confirmer le dépôt', style: TextStyle(color: Colors.white)),
            ),
          ),
        ]),
      ]),
    );
  }

  // ===== ÉTAPE 2 : SUCCÈS =====
  Widget _buildSuccessStep() {
    return Center(
      key: const ValueKey(2),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            const Text('Dépôt réussi !',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _receiptCard(),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Retour accueil'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.arrow_downward, size: 16),
                  label: const Text('Nouveau dépôt'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _receiptCard() {
    if (_result == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(children: [
        _rLine('Réf.', _result!['reference'] ?? ''),
        _rLine('Client', _result!['clientName'] ?? ''),
        _rLine('Compte', _result!['accountNumber'] ?? ''),
        _rLine('Montant', '${_fmt.format((_result!['amount'] as num).toInt())} FCFA'),
        if ((_result!['callboxCommission'] as num) > 0)
          _rLine('Votre commission', '${_fmt.format((_result!['callboxCommission'] as num).toInt())} FCFA',
              color: Colors.green),
        _rLine('Nouveau float', '${_fmt.format((_result!['newFloat'] as num).toInt())} FCFA'),
      ]),
    );
  }

  Widget _rLine(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: color)),
        ],
      ),
    );
  }

  Widget _progressBar(int step) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: List.generate(3, (i) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            height: 4,
            decoration: BoxDecoration(
              color: i <= step ? Colors.green : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        )),
      ),
    );
  }
}
