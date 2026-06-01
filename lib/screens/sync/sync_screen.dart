import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/sync_provider.dart';

class SyncScreen extends StatelessWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Statut connexion
            Card(
              child: ListTile(
                leading: Icon(
                  sync.isOnline ? Icons.wifi : Icons.wifi_off,
                  color: sync.isOnline ? Colors.green : Colors.red,
                ),
                title: Text(sync.isOnline ? 'En ligne' : 'Hors ligne'),
                subtitle: Text(sync.isOnline
                    ? 'Connexion internet disponible'
                    : 'Les operations seront synchronisees plus tard'),
              ),
            ),
            const SizedBox(height: 12),

            // Compteurs
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: _counter('En attente', sync.pendingCount, Colors.orange),
                    ),
                    Container(width: 1, height: 40, color: Colors.grey[300]),
                    Expanded(
                      child: _counter('Clients caches', sync.cachedClientCount, theme.primaryColor),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Dernier message
            if (sync.lastSyncMessage != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(sync.lastSyncMessage!),
                ),
              ),
            const SizedBox(height: 24),

            // Boutons
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: sync.isSyncing || !sync.isOnline
                    ? null
                    : () async {
                        final result = await sync.syncNow();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${result.synced} synchronise(s), ${result.failed} echec(s)')),
                          );
                        }
                      },
                icon: sync.isSyncing
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.sync),
                label: Text(sync.isSyncing ? 'Synchronisation...' : 'Synchroniser maintenant'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: sync.isSyncing || !sync.isOnline
                    ? null
                    : () async {
                        final count = await sync.downloadClients();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$count clients telecharges')),
                          );
                        }
                      },
                icon: const Icon(Icons.cloud_download),
                label: const Text('Telecharger les clients'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _counter(String label, int count, Color color) {
    return Column(
      children: [
        Text('$count', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }
}
