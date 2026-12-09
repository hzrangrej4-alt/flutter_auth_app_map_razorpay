import 'dart:math';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../models/order.dart';
import '../models/picked_location.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/payment_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';
import '../widgets/custom_text_field.dart';
import 'order_tracking_screen.dart';
import 'pick_location_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _couponController = TextEditingController();
  final _orderNotesController = TextEditingController();
  final _riderNotesController = TextEditingController();
  String _selectedPaymentMethod = 'Online'; // 'Online' (Razorpay) or 'COD'
  bool _isPlacing = false;

  final List<Map<String, dynamic>> _paymentOptions = const [
    {
      'name': 'Pay online (UPI, Cards, Netbanking, Wallets)',
      'id': 'Online',
      'icon': Icons.account_balance_wallet_rounded
    },
    {
      'name': 'Cash on Delivery (Pay cash on arrival)',
      'id': 'COD',
      'icon': Icons.payments_rounded
    },
  ];

  @override
  void dispose() {
    _couponController.dispose();
    _orderNotesController.dispose();
    _riderNotesController.dispose();
    super.dispose();
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Bottom sheet: pick a saved address, or open the map to use the current location.
  Future<void> _changeAddress() async {
    final cart = CartService.instance;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Deliver to',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.my_location_rounded,
                    color: AppColors.primary),
                title: const Text('Use current location / pick on map',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickOnMap();
                },
              ),
              const Divider(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView(
                  shrinkWrap: true,
                  children: Session.savedAddresses
                      .map((addr) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Session.coordsFor(addr) != null
                                  ? Icons.location_on_rounded
                                  : Icons.home_outlined,
                              color: AppColors.textMuted,
                            ),
                            title: Text(addr,
                                style: const TextStyle(fontSize: 13)),
                            trailing: addr == cart.deliveryAddress
                                ? const Icon(Icons.check_circle_rounded,
                                    color: AppColors.primary, size: 20)
                                : null,
                            onTap: () {
                              cart.setDeliveryAddress(addr);
                              Navigator.pop(ctx);
                            },
                          ))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickOnMap() async {
    final cart = CartService.instance;
    final start = (cart.deliveryLat != null && cart.deliveryLng != null)
        ? LatLng(cart.deliveryLat!, cart.deliveryLng!)
        : null;
    final picked = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(builder: (_) => PickLocationScreen(initial: start)),
    );
    if (picked == null) return;
    await Session.addAddress(picked.address, lat: picked.lat, lng: picked.lng);
    cart.setDeliveryLocation(picked.address, picked.lat, picked.lng);
  }

  Future<void> _placeOrder() async {
    final cart = CartService.instance;
    if (cart.items.isEmpty || _isPlacing) return;

    // Get the first restaurant from cart (assuming single-restaurant cart for now)
    final firstItem = cart.items.values.first;
    final restaurant = firstItem.restaurant;

    final isOnline = _selectedPaymentMethod == 'Online';
    if (isOnline && Session.email.isEmpty) {
      _toast('Please sign in to pay online.');
      return;
    }

    setState(() => _isPlacing = true);

    final userEmail =
        Session.email.isNotEmpty ? Session.email : 'student@campus.edu';
    final randomCode = '#DLV-${100 + Random().nextInt(900)}';
    final orderItems = cart.items.values
        .map((i) => OrderItem(
            name: i.item.name, price: i.item.price, quantity: i.quantity))
        .toList();
    var total = cart.grandTotal;
    var razorpayOrderId = '';
    var paymentId = '';
    var signature = '';

    // ---- Online payment: backend prices the cart + creates the Razorpay order,
    // the sheet collects the money, the backend verifies the signature below.
    if (isOnline) {
      final quote = await ApiService.createPaymentOrder(
        userEmail: userEmail,
        restaurantId: restaurant.id,
        lines: cart.items.entries
            .map((e) => {'id': e.key, 'qty': e.value.quantity})
            .toList(),
        coupon: cart.appliedCoupon,
      );
      if (!quote.ok) {
        if (mounted) setState(() => _isPlacing = false);
        _toast(
            quote.message.isEmpty ? 'Could not start payment.' : quote.message);
        return;
      }

      final amountPaise = (quote.data['amountPaise'] as num).toInt();
      final outcome = await PaymentService.pay(
        keyId: quote.data['keyId'].toString(),
        razorpayOrderId: quote.data['razorpayOrderId'].toString(),
        amountPaise: amountPaise,
        email: Session.email,
        phone: Session.phone,
        description: restaurant.name,
      );
      if (!outcome.success) {
        if (mounted) setState(() => _isPlacing = false);
        _toast(outcome.cancelled ? 'Payment cancelled.' : outcome.message);
        return;
      }
      razorpayOrderId = outcome.razorpayOrderId;
      paymentId = outcome.paymentId;
      signature = outcome.signature;
      total = amountPaise / 100;
    }

    // ---- Save the order (the backend verifies the payment signature here).
    // Money may already be taken at this point, so retry a few times on failure.
    var apiResult = await _saveOrder(
      userEmail,
      restaurant.name,
      orderItems,
      total,
      randomCode,
      isOnline,
      razorpayOrderId,
      paymentId,
      signature,
      orderNotes: _orderNotesController.text.trim(),
      riderNotes: _riderNotesController.text.trim(),
    );
    for (var attempt = 1; isOnline && !apiResult.ok && attempt < 3; attempt++) {
      await Future.delayed(const Duration(seconds: 2));
      apiResult = await _saveOrder(
        userEmail,
        restaurant.name,
        orderItems,
        total,
        randomCode,
        isOnline,
        razorpayOrderId,
        paymentId,
        signature,
        orderNotes: _orderNotesController.text.trim(),
        riderNotes: _riderNotesController.text.trim(),
      );
    }

    if (isOnline && !apiResult.ok) {
      if (!mounted) return;
      setState(() => _isPlacing = false);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Payment received'),
          content: Text(
            'Your payment went through, but we could not confirm the order '
            '(${apiResult.message}).\n\nPlease keep this payment ID and contact support:\n$paymentId',
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('OK'))
          ],
        ),
      );
      return;
    }
    if (!apiResult.ok && apiResult.message.isNotEmpty) {
      debugPrint(
          'Order Sheet Sync Error: ${apiResult.message}'); // COD: continue locally
    }

    final order = StudentOrder(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      restaurantId: restaurant.id,
      stallName: restaurant.name,
      stallLocation: cart.deliveryAddress,
      items: orderItems,
      total: total,
      pickupTimeWindow: '${restaurant.deliveryTimeMinutes} mins delivery',
      pickupCode: randomCode,
      createdAt: DateTime.now(),
      lat: cart.deliveryLat,
      lng: cart.deliveryLng,
      status: 'Order Confirmed',
    );
    await OrderService.addOrder(order);

    cart.clearCart();

    if (!mounted) return;
    setState(() => _isPlacing = false);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            OrderTrackingScreen(order: order, restaurant: restaurant),
      ),
    );
  }

  Future<ApiResult> _saveOrder(
    String userEmail,
    String restaurantName,
    List<OrderItem> items,
    double total,
    String pickupCode,
    bool isOnline,
    String razorpayOrderId,
    String paymentId,
    String signature, {
    String orderNotes = '',
    String riderNotes = '',
  }) {
    final cart = CartService.instance;
    return ApiService.createOrder(
      userEmail: userEmail,
      restaurantName: restaurantName,
      items: items.map((e) => e.toJson()).toList(),
      total: total,
      address: cart.deliveryAddress,
      lat: cart.deliveryLat,
      lng: cart.deliveryLng,
      paymentMethod: isOnline ? 'Razorpay' : 'COD',
      pickupCode: pickupCode,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: paymentId,
      razorpaySignature: signature,
      orderNotes: orderNotes,
      riderNotes: riderNotes,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: AppColors.textDark,
        title: const Text('Checkout',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: CartService.instance,
          builder: (context, _) {
            final cart = CartService.instance;
            if (cart.items.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.remove_shopping_cart_rounded,
                        size: 54, color: AppColors.textMuted),
                    SizedBox(height: 16),
                    Text('Your cart is empty',
                        style: TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 18)),
                    SizedBox(height: 6),
                    Text('Explore top restaurants and add some food!',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              );
            }
            final restaurant = cart.items.values.first.restaurant;

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Delivery Address Section (tap to change / use current location)
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _changeAddress,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.home_rounded,
                                    color: AppColors.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('DELIVERING TO',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark)),
                                    const SizedBox(height: 2),
                                    Text(cart.deliveryAddress,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '${restaurant.deliveryTimeMinutes} mins estimated arrival',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                              ),
                              const Text('CHANGE',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Ordered Items List
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(restaurant.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                            const SizedBox(height: 2),
                            Text(restaurant.cuisines,
                                style: const TextStyle(
                                    color: AppColors.textMuted, fontSize: 12)),
                            const Divider(height: 20),
                            ...cart.items.values.map((cartItem) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Icon(
                                      cartItem.item.isVeg
                                          ? Icons.crop_square_rounded
                                          : Icons.change_history_rounded,
                                      size: 14,
                                      color: cartItem.item.isVeg
                                          ? const Color(0xFF2FAE60)
                                          : AppColors.error,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(cartItem.item.name,
                                          style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.inputFill,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          InkWell(
                                            onTap: () =>
                                                cart.removeItem(cartItem.item),
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 4),
                                              child: Icon(Icons.remove,
                                                  size: 14,
                                                  color: AppColors.primary),
                                            ),
                                          ),
                                          Text('${cartItem.quantity}',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 12.5)),
                                          InkWell(
                                            onTap: () => cart.addItem(
                                                restaurant, cartItem.item),
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: 8, vertical: 4),
                                              child: Icon(Icons.add,
                                                  size: 14,
                                                  color: AppColors.primary),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Text(
                                        '₹${cartItem.subtotal.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5)),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Apply Coupon Section
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: cart.appliedCoupon.isNotEmpty
                            ? Row(
                                children: [
                                  const Icon(Icons.verified_rounded,
                                      color: Color(0xFF2FAE60), size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Coupon ${cart.appliedCoupon} applied! (Saved ₹${cart.discountAmount.toStringAsFixed(0)})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: Color(0xFF2FAE60)),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close_rounded,
                                        size: 18),
                                    onPressed: () => cart.removeCoupon(),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  const Icon(Icons.local_offer_rounded,
                                      color: AppColors.primary, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _couponController,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      decoration: const InputDecoration(
                                        hintText:
                                            'Enter coupon (e.g. WELCOME50)',
                                        hintStyle: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted),
                                        isDense: true,
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                    ),
                                    onPressed: () {
                                      final code =
                                          _couponController.text.trim();
                                      if (code.isNotEmpty) {
                                        cart.applyCoupon(code);
                                      }
                                    },
                                    child: const Text('APPLY',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11)),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 16),

                      // Bill Summary
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Bill Details',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 15)),
                            const SizedBox(height: 12),
                            _buildBillRow('Item Total',
                                '₹${cart.itemTotal.toStringAsFixed(0)}'),
                            const SizedBox(height: 8),
                            _buildBillRow(
                              'Delivery Partner Fee',
                              cart.deliveryFee == 0
                                  ? 'FREE'
                                  : '₹${cart.deliveryFee.toStringAsFixed(0)}',
                              valueColor: cart.deliveryFee == 0
                                  ? const Color(0xFF2FAE60)
                                  : AppColors.textDark,
                            ),
                            const SizedBox(height: 8),
                            _buildBillRow(
                                'Govt Taxes & Restaurant Charges (5%)',
                                '₹${cart.taxesAndGovtCharges.toStringAsFixed(0)}'),
                            if (cart.discountAmount > 0) ...[
                              const SizedBox(height: 8),
                              _buildBillRow(
                                'Discount Savings',
                                '-₹${cart.discountAmount.toStringAsFixed(0)}',
                                valueColor: const Color(0xFF2FAE60),
                              ),
                            ],
                            const Divider(height: 22),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('TO PAY',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15)),
                                Text(
                                  '₹${cart.grandTotal.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                      color: AppColors.primary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Payment Method Selector
                      const Text('Choose Payment Method',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          children: _paymentOptions.map((opt) {
                            final isSelected =
                                _selectedPaymentMethod == opt['id'];
                            return InkWell(
                              onTap: () => setState(() =>
                                  _selectedPaymentMethod = opt['id'] as String),
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                child: Row(
                                  children: [
                                    Icon(opt['icon'] as IconData,
                                        color: AppColors.primary, size: 22),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        opt['name'] as String,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: isSelected
                                          ? AppColors.primary
                                          : Colors.grey.shade400,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Special Instructions',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 14)),
                      const SizedBox(height: 8),
                      CustomTextField(
                        controller: _orderNotesController,
                        label: 'Order Notes (restaurant)',
                        hint: 'e.g. Extra cheese, no onions',
                        icon: Icons.note_alt_rounded,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _riderNotesController,
                        label: 'Rider Notes (delivery partner)',
                        hint: 'e.g. Call before arriving, leave at reception',
                        icon: Icons.two_wheeler_rounded,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),

                // Pay & Place Order Bottom Sheet
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, -3)),
                    ],
                  ),
                  child: PrimaryButton(
                    text:
                        'PAY ₹${cart.grandTotal.toStringAsFixed(0)} • PLACE ORDER',
                    isLoading: _isPlacing,
                    onPressed: _placeOrder,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBillRow(String label, String value,
      {Color valueColor = AppColors.textDark}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
        Text(value,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: valueColor)),
      ],
    );
  }
}
