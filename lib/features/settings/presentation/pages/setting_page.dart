import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../shop/presentation/providers/shop_controller.dart';
import '../providers/printer_controller.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final shopState = ref.watch(shopControllerProvider);
    final printerState = ref.watch(printerControllerProvider);

    ref.listen<PrinterState>(printerControllerProvider, (previous, next) {
      if (previous?.errorMessage != next.errorMessage &&
          next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFD94578),
          ),
        );
        Future<void>(() {
          if (!mounted) {
            return;
          }
          ref.read(printerControllerProvider.notifier).clearError();
        });
      }

      if (previous?.status != next.status &&
          next.status == PrinterStatus.connected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Printer connected'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF2CBE8C),
          ),
        );
      }
    });

    final shopName =
        shopState.shop.name.isEmpty ? 'Your Shop' : shopState.shop.name;
    final initials = _buildInitials(shopName);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F6FF),
              Color(0xFFF5FBFF),
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            _buildProfileCard(
              context,
              initials: initials,
              shopName: shopName,
            ),
            const SizedBox(height: 16),
            _buildSectionTitle('Management'),
            const SizedBox(height: 8),
            _buildActionGroup([
              _buildActionTile(
                context,
                icon: Icons.inventory_2_rounded,
                title: 'Products',
                subtitle: 'Manage stock and barcodes',
                onTap: () => context.push('/products'),
              ),
              _buildActionTile(
                context,
                icon: Icons.store_rounded,
                title: 'Shop Details',
                subtitle: 'Update business info',
                onTap: () => context.push('/shop'),
              ),
            ]),
            const SizedBox(height: 16),
            _buildSectionTitle('Hardware'),
            const SizedBox(height: 8),
            _buildPrinterCard(context, printerState),
            const SizedBox(height: 12),
            Text(
              'Tip: Pair your Bluetooth printer from phone settings first, then tap Refresh.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: const Color(0xFF7A80A2)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(
    BuildContext context, {
    required String initials,
    required String shopName,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF5B4CFF),
            Color(0xFF786BFF),
            Color(0xFF59C8FF),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.24),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  shopName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Color(0xFF70779D),
        letterSpacing: 1,
      ),
    );
  }

  Widget _buildActionGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6E9FF)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: AppTheme.accentColor.withValues(alpha: 0.25),
        ),
        child: Icon(icon, color: AppTheme.primaryColor),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }

  Widget _buildPrinterCard(BuildContext context, PrinterState printerState) {
    final connected = printerState.connectedMac != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6E9FF)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppTheme.secondaryColor.withValues(alpha: 0.3),
                ),
                child: const Icon(
                  Icons.print_rounded,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thermal Printer',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      connected
                          ? (printerState.connectedName ?? 'Printer connected')
                          : 'No printer connected',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF7A80A2),
                          ),
                    ),
                  ],
                ),
              ),
              if (connected)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0xFFD9F7EA),
                  ),
                  child: const Text(
                    'CONNECTED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A9667),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: printerState.status == PrinterStatus.scanning ||
                          printerState.status == PrinterStatus.connecting
                      ? null
                      : () {
                          ref
                              .read(printerControllerProvider.notifier)
                              .refresh();
                        },
                  icon: printerState.status == PrinterStatus.scanning ||
                          printerState.status == PrinterStatus.connecting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    AppSettings.openAppSettings(
                        type: AppSettingsType.bluetooth);
                  },
                  icon: const Icon(Icons.settings_bluetooth_rounded),
                  label: const Text('Bluetooth'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _buildInitials(String shopName) {
    final parts = shopName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'S';
    }

    return parts
        .take(2)
        .map((part) => part.substring(0, 1).toUpperCase())
        .join();
  }
}