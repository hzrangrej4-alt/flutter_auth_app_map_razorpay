import 'package:flutter/material.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import 'coupons_screen.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'saved_addresses_screen.dart';

/// Full-featured user account management screen (Universal food delivery).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // User Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3)),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      Session.initial,
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Session.name.isEmpty ? 'Food Lover' : Session.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textDark),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          Session.email.isEmpty ? 'user@example.com' : Session.email,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (Session.phone.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            Session.phone,
                            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_note_rounded, color: AppColors.primary, size: 28),
                    onPressed: () async {
                      final updated = await Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                      );
                      if (updated == true && mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text('ORDERS & OFFERS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
            const SizedBox(height: 8),

            _ProfileTile(
              icon: Icons.receipt_long_outlined,
              label: 'My Orders',
              subtitle: 'Active deliveries, order status & receipts',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OrdersScreen()),
              ),
            ),
            _ProfileTile(
              icon: Icons.local_offer_outlined,
              label: 'Coupons & Discounts',
              subtitle: 'Special food vouchers & promotional codes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CouponsScreen()),
              ),
            ),

            const SizedBox(height: 20),
            const Text('ACCOUNT SETTINGS', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
            const SizedBox(height: 8),

            _ProfileTile(
              icon: Icons.person_outline_rounded,
              label: 'Edit Profile Information',
              subtitle: 'Name, email, phone number',
              onTap: () async {
                final updated = await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                );
                if (updated == true && mounted) setState(() {});
              },
            ),
            _ProfileTile(
              icon: Icons.location_on_outlined,
              label: 'Saved Delivery Addresses',
              subtitle: '${Session.savedAddresses.length} addresses configured',
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SavedAddressesScreen()),
                );
                if (mounted) setState(() {});
              },
            ),
            _ProfileTile(
              icon: Icons.notifications_none_rounded,
              label: 'Delivery Notifications',
              subtitle: 'SMS and push updates on food preparation',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Delivery notifications enabled')),
                );
              },
            ),

            const SizedBox(height: 20),
            const Text('HELP & SUPPORT', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.textMuted, letterSpacing: 0.8)),
            const SizedBox(height: 8),

            _ProfileTile(
              icon: Icons.support_agent_rounded,
              label: '24/7 Food & Delivery Support',
              subtitle: 'Report missing items, refund, or driver help',
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                  builder: (ctx) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('HiddenBite Support Team', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                        SizedBox(height: 8),
                        Text('We are here to assist with your food delivery!', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                        SizedBox(height: 16),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.email_outlined, color: AppColors.primary),
                          title: Text('support@hiddenbite.com', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.phone_in_talk_outlined, color: AppColors.primary),
                          title: Text('Toll Free: 1800-FOOD-HELP', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            _ProfileTile(
              icon: Icons.shield_outlined,
              label: 'Privacy Policy & Terms',
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('100% Secure & Encrypted Data')),
                );
              },
            ),

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            _ProfileTile(
              icon: Icons.logout_rounded,
              label: 'Log out',
              color: AppColors.error,
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Log out'),
                    content: const Text('Are you sure you want to log out of your account?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Log out', style: TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await Session.clear();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.color = AppColors.textDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color == AppColors.error
                      ? AppColors.error.withValues(alpha: 0.1)
                      : AppColors.inputFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: color == AppColors.error ? AppColors.error : AppColors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
