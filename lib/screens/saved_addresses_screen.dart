import 'package:flutter/material.dart';
import '../models/picked_location.dart';
import '../services/cart_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import 'pick_location_screen.dart';

class SavedAddressesScreen extends StatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  /// Opens the map (current location / drag pin / search) and saves the result.
  Future<void> _addFromMap() async {
    final picked = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(builder: (_) => const PickLocationScreen()),
    );
    if (picked == null) return;
    await Session.addAddress(picked.address, lat: picked.lat, lng: picked.lng);
    CartService.instance.setDeliveryLocation(picked.address, picked.lat, picked.lng);
    if (mounted) setState(() {});
  }

  void _showAddAddressDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add Delivery Address', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: controller,
              label: 'House / Flat / Street Location',
              hint: 'e.g. Flat 302, Palm Heights',
              icon: Icons.location_on_outlined,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                await Session.addAddress(text);
                CartService.instance.setDeliveryAddress(text);
                if (mounted) setState(() {});
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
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
        title: const Text('Saved Addresses', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                text: 'Use current location / pick on map',
                onPressed: _addFromMap,
              ),
              TextButton(
                onPressed: _showAddAddressDialog,
                child: const Text('Or type an address manually'),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: Session.savedAddresses.length,
          itemBuilder: (context, i) {
            final addr = Session.savedAddresses[i];
            final isDefault = Session.defaultAddress == addr;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDefault ? AppColors.primary : Colors.grey.shade200, width: isDefault ? 1.5 : 1),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDefault ? const Color(0xFFFFF3E6) : AppColors.inputFill,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.location_on_rounded, color: isDefault ? AppColors.primary : AppColors.textMuted, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Address #${i + 1}',
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            if (isDefault) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'DEFAULT',
                                  style: TextStyle(color: AppColors.primary, fontSize: 9.5, fontWeight: FontWeight.w900),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          addr,
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20, color: AppColors.textMuted),
                    onSelected: (val) async {
                      if (val == 'default') {
                        Session.defaultAddress = addr;
                        CartService.instance.setDeliveryAddress(addr);
                        setState(() {});
                      } else if (val == 'delete') {
                        await Session.removeAddress(addr);
                        setState(() {});
                      }
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(value: 'default', child: Text('Set as default')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: AppColors.error))),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
