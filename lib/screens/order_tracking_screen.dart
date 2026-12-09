import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../models/order.dart';
import '../models/restaurant.dart';
import '../theme/app_theme.dart';
import '../widgets/delivery_map.dart';
import '../widgets/primary_button.dart';

class OrderTrackingScreen extends StatefulWidget {
  final StudentOrder order;
  final Restaurant restaurant;

  const OrderTrackingScreen({
    super.key,
    required this.order,
    required this.restaurant,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  int _currentStep = 1; // 0: Placed, 1: Food is being prepared, 2: Out for delivery, 3: Delivered
  int _estimatedMinutes = 24;
  Timer? _timer;

  final List<String> _steps = [
    'Order Confirmed',
    'Restaurant is preparing your food',
    'Delivery partner on the way to you',
    'Order Delivered! Enjoy your meal 🎉',
  ];

  @override
  void initState() {
    super.initState();
    _startSimulatedProgress();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startSimulatedProgress() {
    _timer = Timer.periodic(const Duration(seconds: 8), (t) {
      if (!mounted) return;
      if (_currentStep < 3) {
        setState(() {
          _currentStep++;
          if (_estimatedMinutes > 5) _estimatedMinutes -= 7;
        });
      } else {
        t.cancel();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: AppColors.textDark,
        title: const Text('Live Delivery Tracking', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // ETA Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF267E3E), Color(0xFF2FAE60)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF2FAE60).withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6)),
                  ],
                ),
                child: Column(
                  children: [
                    const Text('ESTIMATED ARRIVAL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                    const SizedBox(height: 6),
                    Text(
                      _currentStep == 3 ? 'Delivered' : '$_estimatedMinutes MINS',
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _steps[_currentStep],
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Live map: your location, restaurant and delivery rider
              DeliveryMap(
                step: _currentStep,
                restaurantName: widget.restaurant.name,
                destination: (widget.order.lat != null && widget.order.lng != null)
                    ? LatLng(widget.order.lat!, widget.order.lng!)
                    : null,
              ),
              const SizedBox(height: 16),

              // Step-by-Step Delivery Progress Tracker
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: List.generate(_steps.length, (index) {
                    final isDone = index <= _currentStep;
                    final isCurrent = index == _currentStep;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: isDone ? const Color(0xFF2FAE60) : Colors.grey.shade200,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Icon(
                                  isDone ? Icons.check_rounded : Icons.circle,
                                  size: 14,
                                  color: isDone ? Colors.white : Colors.grey.shade400,
                                ),
                              ),
                            ),
                            if (index < _steps.length - 1)
                              Container(
                                width: 2,
                                height: 32,
                                color: index < _currentStep ? const Color(0xFF2FAE60) : Colors.grey.shade200,
                              ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _steps[index],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isCurrent ? FontWeight.w800 : (isDone ? FontWeight.w600 : FontWeight.w400),
                                color: isDone ? AppColors.textDark : AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),

              // Delivery Partner Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                      child: const Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 26),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ramesh Kumar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                          SizedBox(height: 2),
                          Text('Delivery Partner • Vaccinated', style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const CircleAvatar(
                        backgroundColor: Color(0xFF2FAE60),
                        radius: 18,
                        child: Icon(Icons.call_rounded, size: 18, color: Colors.white),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Calling delivery partner...')),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Order Summary Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(widget.restaurant.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(widget.order.pickupCode, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 13)),
                      ],
                    ),
                    const Divider(height: 20),
                    ...widget.order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${item.quantity}x ${item.name}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                            Text('₹${(item.price * item.quantity).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Paid Amount', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        Text('₹${widget.order.total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              PrimaryButton(
                text: 'Back to Home',
                onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

