/// The signed-in artisan's material orders, newest first, one row per batch.
List<Map<String, dynamic>> orderedBatches(List<Map<String, dynamic>> orders) {
  final materialOrders = orders
      .where(
        (order) =>
            order['orderType'] == 'material_order' &&
            order['status'] != 'rejected' &&
            order['batch'] is Map &&
            (order['batch'] as Map)['batchId'] != null,
      )
      .toList();
  materialOrders.sort(
    (a, b) => (b['createdAt']?.toString() ?? '').compareTo(
      a['createdAt']?.toString() ?? '',
    ),
  );
  final seen = <String>{};
  return materialOrders.where((order) {
    final batch = order['batch'] as Map;
    return seen.add(batch['id'].toString());
  }).toList();
}
