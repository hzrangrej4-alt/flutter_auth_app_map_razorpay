import 'package:flutter/material.dart';
import '../models/order.dart';
import '../services/api_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';

/// Screen listing a student's active & past pre-orders with real-time pickup status codes.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await OrderService.loadOrders();
    if (Session.email.isNotEmpty) {
      final remoteOrders = await ApiService.fetchUserOrders(Session.email);
      for (final r in remoteOrders) {
        final orderId = r['orderId'].toString();
        if (!OrderService.orders.any((o) => o.id == orderId)) {
          // Add remote sheet order
          final order = StudentOrder(
            id: orderId,
            restaurantId: (r['restaurantId'] ?? '').toString(),
            stallName: r['restaurantName'].toString(),
            stallLocation: r['address'].toString(),
            items: [],
            total: double.tryParse(r['total'].toString()) ?? 0,
            pickupTimeWindow: 'Completed',
            pickupCode: r['pickupCode'].toString(),
            createdAt: DateTime.tryParse(r['createdAt'].toString()) ?? DateTime.now(),
            status: r['status'].toString(),
            orderNotes: (r['orderNotes'] ?? '').toString(),
            riderNotes: (r['riderNotes'] ?? '').toString(),
          );
          OrderService.addOrder(order);
        }
      }
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _cancelOrder(StudentOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: const Text('This order will be cancelled and cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cancel')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _loading = true);
    final res = await ApiService.cancelOrder(userEmail: Session.email, orderId: order.id);
    if (mounted) setState(() => _loading = false);
    if (!mounted) return;
    if (res.ok) {
      await OrderService.removeOrder(order.id);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order cancelled.')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message.isEmpty ? 'Cancel failed.' : res.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = OrderService.orders;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: const Text('My Pre-Orders', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : orders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.inputFill,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.receipt_long_outlined, size: 36, color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 18),
                        const Text('No orders placed yet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        const SizedBox(height: 6),
                        const Text(
                          'Pre-order food before your class break to skip the canteen rush!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: orders.length,
                  itemBuilder: (context, i) {
                    final order = orders[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  order.stallName,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3E6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  order.status,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              if (order.status.toLowerCase() != 'cancelled')
                                IconButton(
                                  icon: const Icon(Icons.cancel_rounded, color: AppColors.error, size: 20),
                                  onPressed: () => _cancelOrder(order),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.stallLocation,
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                          const Divider(height: 20),
                          Column(
                            children: order.items
                                .map(
                                  (item) => Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        Text(
                                          '${item.quantity}x ',
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.primary),
                                        ),
                                        Expanded(
                                          child: Text(item.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                                        ),
                                        Text('₹${(item.price * item.quantity).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          if (order.orderNotes.isNotEmpty || order.riderNotes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.inputFill,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (order.orderNotes.isNotEmpty)
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.restaurant_rounded, size: 14, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: RichText(
                                            text: TextSpan(
                                              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                                              children: [
                                                const TextSpan(text: 'Restaurant note: '),
                                                TextSpan(
                                                  text: order.orderNotes,
                                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (order.riderNotes.isNotEmpty) ...[
                                    if (order.orderNotes.isNotEmpty) const SizedBox(height: 6),
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Icon(Icons.two_wheeler_rounded, size: 14, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: RichText(
                                            text: TextSpan(
                                              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
                                              children: [
                                                const TextSpan(text: 'Rider note: '),
                                                TextSpan(
                                                  text: order.riderNotes,
                                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const Divider(height: 20),
                          Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Pickup Code', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                                  Text(
                                    order.pickupCode,
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primaryDark),
                                  ),
                                ],
                              ),
                              const Spacer(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Ready in ${order.pickupTimeWindow}',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textMuted),
                                  ),
                                  Text(
                                    'Total: ₹${order.total.toStringAsFixed(0)}',
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.textDark),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

