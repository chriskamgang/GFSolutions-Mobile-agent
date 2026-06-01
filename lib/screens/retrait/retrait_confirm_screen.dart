import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RetraitConfirmScreen extends StatefulWidget {
  final String clientName;
  final String clientPhone;
  final String accountNumber;
  final double amount;
  final double balance;
  final String? description;

  const RetraitConfirmScreen({
    super.key,
    required this.clientName,
    required this.clientPhone,
    required this.accountNumber,
    required this.amount,
    required this.balance,
    this.description,
  });

  @override
  State<RetraitConfirmScreen> createState() => _RetraitConfirmScreenState();
}

class _RetraitConfirmScreenState extends State<RetraitConfirmScreen> {
  final _otpCtrl = TextEditingController();
  bool _otpValidated = false;
  bool _identityConfirmed = false;

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateFormat('dd/MM/yyyy HH:mm', 'fr_FR').format(DateTime.now());
    final newBalance = widget.balance - widget.amount;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmer le retrait')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.money_off, size: 56, color: Colors.orange[700]),
            const SizedBox(height: 12),
            Text('Retrait de ${_formatAmount(widget.amount)} FCFA',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),

            // Recapitulatif
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  _line('Client', widget.clientName),
                  const Divider(height: 20),
                  _line('Telephone', widget.clientPhone),
                  const Divider(height: 20),
                  _line('Compte', widget.accountNumber),
                  const Divider(height: 20),
                  _line('Montant', '${_formatAmount(widget.amount)} FCFA', bold: true, color: Colors.orange[700]),
                  const Divider(height: 20),
                  _line('Solde actuel', '${_formatAmount(widget.balance)} FCFA'),
                  const Divider(height: 20),
                  _line('Solde apres retrait', '${_formatAmount(newBalance)} FCFA',
                      color: newBalance >= 0 ? Colors.green : Colors.red),
                  if (widget.description != null && widget.description!.isNotEmpty) ...[
                    const Divider(height: 20),
                    _line('Motif', widget.description!),
                  ],
                  const Divider(height: 20),
                  _line('Date', now),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Code OTP
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.security, color: Colors.orange[700], size: 20),
                      const SizedBox(width: 8),
                      Text('Verification OTP',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange[900], fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Demandez au client le code OTP recu par SMS au ${_maskPhone(widget.clientPhone)}',
                    style: TextStyle(fontSize: 12, color: Colors.orange[800]),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '------',
                      hintStyle: TextStyle(color: Colors.grey[400], letterSpacing: 8),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.orange[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.orange[700]!, width: 2),
                      ),
                    ),
                    onChanged: (v) {
                      setState(() => _otpValidated = v.length >= 4);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Confirmation identite
            CheckboxListTile(
              value: _identityConfirmed,
              onChanged: (v) => setState(() => _identityConfirmed = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Je confirme avoir verifie l\'identite du client (piece d\'identite)',
                style: TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(height: 20),

            // Boutons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _otpValidated && _identityConfirmed
                        ? () => Navigator.pop(context, {
                              'confirmed': true,
                              'otpCode': _otpCtrl.text,
                            })
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[700],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.check),
                    label: const Text('Valider le retrait'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              fontSize: bold ? 16 : 13,
              color: color,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }

  String _maskPhone(String phone) {
    if (phone.length < 5) return phone;
    return '${phone.substring(0, 4)}****${phone.substring(phone.length - 2)}';
  }

  String _formatAmount(double amount) {
    return amount.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
  }
}
