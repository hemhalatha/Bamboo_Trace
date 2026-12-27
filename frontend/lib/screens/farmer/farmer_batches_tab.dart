import 'package:flutter/material.dart';

import '../../config/bamboo_types.dart';
import '../../services/api_service.dart';
import '../../utils/batch_price.dart';
import '../../utils/error_messages.dart';
import '../../widgets/remote_image.dart';
import 'add_batch_page.dart';

class FarmerBatchesTab extends StatefulWidget {
  FarmerBatchesTab({
    super.key,
    Future<List<Map<String, dynamic>>> Function()? loadBatches,
  }) : loadBatches = loadBatches ?? ApiService().getBatches;

  final Future<List<Map<String, dynamic>>> Function() loadBatches;

  @override
  State<FarmerBatchesTab> createState() => _FarmerBatchesTabState();
}

class _FarmerBatchesTabState extends State<FarmerBatchesTab> {
  late Future<List<Map<String, dynamic>>> _batches = widget.loadBatches();

  Future<void> _addBatch() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddBatchPage()),
    );
    if (mounted && saved == true) {
      final refreshed = widget.loadBatches();
      setState(() {
        _batches = refreshed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Batches',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: _addBatch,
                    icon: const Icon(Icons.add),
                    label: const Text('Add Batch'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _batches,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(friendlyErrorMessage(snapshot.error)),
                    );
                  }
                  final batches = snapshot.data ?? [];
                  if (batches.isEmpty) {
                    return const Center(child: Text('No batches listed yet.'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: batches.length,
                    itemBuilder: (context, index) =>
                        _BatchCard(data: batches[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quantity = data['quantityAvailable'] ?? data['quantity'] ?? 0;
    final unit = data['quantityUnit'] ?? 'kg';
    final status = (data['status'] ?? 'available').toString().replaceAll(
      '_',
      ' ',
    );
    final side = MediaQuery.sizeOf(context).width < 400 ? 64.0 : 88.0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RemoteImage(
              imageUrl: data['imageUrl']?.toString(),
              height: side,
              width: side,
              icon: Icons.grass,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        displayBambooType(data['type']),
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        status,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Batch ID: ${data['batchId']}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text('Available: $quantity $unit'),
                  Text('Location: ${data['location']}'),
                  if (data['price'] case final num price)
                    Text(batchUnitPrice(price, unit)),
                  if (data['availableFromDate'] != null)
                    Text('Available from: ${data['availableFromDate']}'),
                  if (data['expectedHarvestDate'] != null)
                    Text('Expected harvest: ${data['expectedHarvestDate']}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
