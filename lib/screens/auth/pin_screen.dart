import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cash_provider.dart';
import '../../providers/sync_provider.dart';

class PinScreen extends StatefulWidget {
  const PinScreen({super.key});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _pinCtrl = TextEditingController();
  bool _isSettingPin = false;
  String? _firstPin;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _isSettingPin = !auth.hasPinSet;
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _onPinComplete(String pin) async {
    final auth = context.read<AuthProvider>();

    if (_isSettingPin) {
      if (_firstPin == null) {
        setState(() {
          _firstPin = pin;
          _error = null;
        });
        _pinCtrl.clear();
        return;
      }

      if (pin != _firstPin) {
        setState(() {
          _error = 'Les PINs ne correspondent pas';
          _firstPin = null;
        });
        _pinCtrl.clear();
        return;
      }

      await auth.setPin(pin);
      if (mounted) {
        final dest = auth.isCallbox ? '/callbox' : '/';
        if (!auth.isCallbox) {
          await context.read<CashProvider>().init();
          await context.read<SyncProvider>().init();
        }
        context.go(dest);
      }
    } else {
      final valid = await auth.verifyPin(pin);
      if (valid) {
        if (mounted) {
          final dest = auth.isCallbox ? '/callbox' : '/';
          if (!auth.isCallbox) {
            await context.read<CashProvider>().init();
            await context.read<SyncProvider>().init();
          }
          context.go(dest);
        }
      } else {
        setState(() => _error = 'PIN incorrect');
        _pinCtrl.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();

    String title;
    String subtitle;
    if (_isSettingPin) {
      if (_firstPin == null) {
        title = 'Creer votre PIN';
        subtitle = 'Choisissez un code PIN a 4 chiffres';
      } else {
        title = 'Confirmer le PIN';
        subtitle = 'Saisissez a nouveau votre PIN';
      }
    } else {
      title = 'Entrer le PIN';
      subtitle = auth.isCallbox
          ? 'Bonjour ${auth.callbox?.displayName ?? ""}'
          : 'Bonjour ${auth.agent?.firstName ?? ""}';
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 56, color: theme.primaryColor),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey[600])),
              const SizedBox(height: 32),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
              ],
              _buildPinInput(context, theme),
              const SizedBox(height: 24),
              if (!_isSettingPin)
                TextButton(
                  onPressed: () => auth.logout(),
                  child: const Text('Deconnexion'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinInput(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: TextField(
        controller: _pinCtrl,
        keyboardType: TextInputType.number,
        obscureText: true,
        maxLength: 4,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 28, letterSpacing: 16, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          counterText: '',
          hintText: '----',
          hintStyle: TextStyle(color: Colors.grey[400], letterSpacing: 16),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: theme.primaryColor, width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
        ),
        onChanged: (value) {
          if (value.length == 4) {
            _onPinComplete(value);
          }
        },
      ),
    );
  }
}
