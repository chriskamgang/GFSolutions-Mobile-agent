import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../db/local_database.dart';

class ClientSearchWidget extends StatefulWidget {
  final Function(Map<String, dynamic>) onClientSelected;
  final Map<String, dynamic>? selectedClient;

  const ClientSearchWidget({
    super.key,
    required this.onClientSelected,
    this.selectedClient,
  });

  @override
  State<ClientSearchWidget> createState() => _ClientSearchWidgetState();
}

class _ClientSearchWidgetState extends State<ClientSearchWidget> {
  final _searchCtrl = TextEditingController();
  final _db = LocalDatabase();
  List<Map<String, dynamic>> _results = [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.length < 2) {
      setState(() => _results = []);
      return;
    }

    setState(() => _searching = true);
    final results = await _db.searchCachedClients(query);
    if (mounted) {
      setState(() {
        _results = results;
        _searching = false;
      });
    }
  }

  Future<void> _scanQr() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _QrScanPage()),
    );

    if (result == null || !mounted) return;

    final client = await _db.getCachedClientByQr(result);
    if (client != null) {
      widget.onClientSelected(client);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Client non trouve. Verifiez le QR code ou synchronisez les clients.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Client selectionne
    if (widget.selectedClient != null) {
      return _buildSelectedClient();
    }

    return Column(
      children: [
        // Barre de recherche + QR
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Nom, telephone ou numero client...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : null,
                ),
                onChanged: _search,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5A623),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                onPressed: _scanQr,
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                tooltip: 'Scanner QR',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Resultats
        if (_results.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _results.length,
              separatorBuilder: (_, _) => Divider(height: 1, color: Colors.grey[100]),
              itemBuilder: (_, i) {
                final c = _results[i];
                final name = c['raisonSociale']?.toString().isNotEmpty == true
                    ? c['raisonSociale']
                    : '${c['firstName']} ${c['lastName']}';
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFF1B2A4A),
                    child: Text(
                      name.toString().isNotEmpty ? name[0].toUpperCase() : '?',
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  ),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  subtitle: Text('${c['clientNumber'] ?? ''} - ${c['phone'] ?? ''}', style: const TextStyle(fontSize: 11)),
                  trailing: Text('${c['accountNumber'] ?? ''}', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                  onTap: () {
                    widget.onClientSelected(c);
                    _searchCtrl.clear();
                    setState(() => _results = []);
                  },
                );
              },
            ),
          ),

        if (_results.isEmpty && _searchCtrl.text.length >= 2 && !_searching)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Aucun client trouve', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          ),
      ],
    );
  }

  Widget _buildSelectedClient() {
    final c = widget.selectedClient!;
    final name = c['raisonSociale']?.toString().isNotEmpty == true
        ? c['raisonSociale']
        : '${c['firstName']} ${c['lastName']}';
    final balance = (c['accountBalance'] as num?)?.toDouble() ?? 0;

    return Card(
      color: Colors.green[50],
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.green,
              child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  Text('${c['accountNumber'] ?? ''} - ${c['phone'] ?? ''}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                  Text('Solde: ${_formatAmount(balance)} FCFA',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green)),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: () => widget.onClientSelected({}),
            ),
          ],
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

// Page de scan QR
class _QrScanPage extends StatefulWidget {
  const _QrScanPage();

  @override
  State<_QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<_QrScanPage> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner QR Client')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_scanned) return;
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                _scanned = true;
                Navigator.pop(context, barcodes.first.rawValue);
              }
            },
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFF5A623), width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Text(
              'Placez le QR code du client dans le cadre',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
