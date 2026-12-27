import 'package:bambootrace/utils/ordered_batches.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only purchased material batches appear, most recent first', () {
    final orders = [
      {
        'orderType': 'material_order',
        'status': 'accepted',
        'createdAt': '2026-01-01T00:00:00Z',
        'batch': {'id': 'a', 'batchId': 'BT-A'},
      },
      {
        'orderType': 'product_order',
        'status': 'accepted',
        'createdAt': '2026-04-01T00:00:00Z',
        'batch': {'id': 'x', 'batchId': 'BT-X'},
      },
      {
        'orderType': 'material_order',
        'status': 'accepted',
        'createdAt': '2026-03-01T00:00:00Z',
        'batch': {'id': 'b', 'batchId': 'BT-B'},
      },
      {
        'orderType': 'material_order',
        'status': 'rejected',
        'createdAt': '2026-05-01T00:00:00Z',
        'batch': {'id': 'c', 'batchId': 'BT-C'},
      },
      {
        'orderType': 'material_order',
        'status': 'accepted',
        'createdAt': '2026-02-01T00:00:00Z',
        'batch': {'id': 'a', 'batchId': 'BT-A'},
      },
    ];
    expect(orderedBatches(orders).map((o) => (o['batch'] as Map)['batchId']), [
      'BT-B',
      'BT-A',
    ]);
  });
}
