import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '../../providers/app_providers.dart';
import '../../services/printer_service.dart';
import '../../services/settings_storage.dart';
import '../../utils/app_theme.dart';

class PengaturanScreen extends ConsumerStatefulWidget {
  const PengaturanScreen({super.key});

  @override
  ConsumerState<PengaturanScreen> createState() => _PengaturanScreenState();
}

class _PengaturanScreenState extends ConsumerState<PengaturanScreen> {
  final _businessNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _printerService = PrinterService();
  List<BluetoothDevice> _devices = [];
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(appSettingsProvider);
    _businessNameCtrl.text = settings.businessName;
    _addressCtrl.text = settings.businessAddress;
    _waCtrl.text = settings.ownerWhatsApp;
  }

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _addressCtrl.dispose();
    _waCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Sistem'),
        actions: [
          TextButton(
            onPressed: _saveSettings,
            child: const Text('Simpan',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Informasi Bisnis ───────────────────────────────────────
            _SectionHeader(
              icon: Icons.store_outlined,
              title: 'Informasi Bisnis',
            ),
            _SettingsCard(
              children: [
                TextField(
                  controller: _businessNameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nama Bisnis'),
                ),
                const Gap(AppSpacing.sm),
                TextField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Alamat'),
                ),
              ],
            ),
            const Gap(AppSpacing.lg),

            // ── WhatsApp ───────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.message_outlined,
              title: 'Integrasi WhatsApp',
            ),
            _SettingsCard(
              children: [
                TextField(
                  controller: _waCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp Pemilik',
                    hintText: '+628123456789',
                    prefixIcon: Icon(Icons.phone_outlined),
                    helperText:
                        'Bukti QRIS akan dikirim ke nomor ini',
                  ),
                ),
              ],
            ),
            const Gap(AppSpacing.lg),

            // ── Printer ────────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.print_outlined,
              title: 'Pengaturan Printer Thermal',
            ),
            _SettingsCard(
              children: [
                // Tipe printer
                Text('Tipe Koneksi',
                    style: Theme.of(context).textTheme.bodyMedium),
                const Gap(8),
                Row(
                  children: ['bluetooth', 'usb', 'network'].map((type) {
                    final label = {
                      'bluetooth': 'Bluetooth',
                      'usb': 'USB',
                      'network': 'Jaringan',
                    }[type]!;
                    final icon = {
                      'bluetooth': Icons.bluetooth,
                      'usb': Icons.usb,
                      'network': Icons.wifi,
                    }[type]!;
                    final isSelected = settings.printerType == type;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                            right: type != 'network' ? 8 : 0),
                        child: GestureDetector(
                          onTap: () => ref
                              .read(appSettingsProvider.notifier)
                              .update(settings.copyWith(printerType: type)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryContainer
                                  : AppColors.surfaceLow,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary.withOpacity(0.5)
                                    : AppColors.outlineVariant,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(icon,
                                    size: 20,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.outline),
                                const Gap(4),
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.onSurfaceVariant,
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const Gap(AppSpacing.md),

                // Scan Bluetooth Devices
                if (settings.printerType == 'bluetooth') ...[
                  Row(
                    children: [
                      Text('Perangkat Bluetooth',
                          style: Theme.of(context).textTheme.bodyMedium),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _isScanning ? null : _scanDevices,
                        icon: _isScanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))
                            : const Icon(Icons.refresh, size: 16),
                        label: Text(
                            _isScanning ? 'Scanning...' : 'Scan'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (_devices.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLow,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: const Center(
                        child: Text(
                          'Tekan Scan untuk mencari printer Bluetooth',
                          style:
                              TextStyle(color: AppColors.outline, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ..._devices.map((device) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.bluetooth,
                              color: AppColors.primary),
                          title: Text(device.name ?? 'Unknown Device'),
                          subtitle: Text(device.address ?? ''),
                          trailing: ElevatedButton(
                            onPressed: () => _connectPrinter(device),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              textStyle: const TextStyle(fontSize: 12),
                            ),
                            child: const Text('Connect'),
                          ),
                        )),
                ],

                const Gap(AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: _testPrint,
                  icon: const Icon(Icons.print, size: 16),
                  label: const Text('Test Cetak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primaryContainer),
                  ),
                ),
              ],
            ),
            const Gap(AppSpacing.lg),

            // ── Struk ──────────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.receipt_outlined,
              title: 'Format Struk',
            ),
            _SettingsCard(
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cetak Otomatis Setelah Transaksi'),
                  subtitle: const Text(
                    'Struk langsung dicetak tanpa konfirmasi',
                    style: TextStyle(color: AppColors.outline, fontSize: 12),
                  ),
                  value: settings.autoPrintReceipt,
                  onChanged: (v) =>
                      ref.read(appSettingsProvider.notifier).updateAutoPrint(v),
                  activeThumbColor: AppColors.primary,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.preview_outlined,
                      color: AppColors.onSurfaceVariant),
                  title: const Text('Preview Struk'),
                  subtitle: const Text(
                    'Lihat tampilan struk sebelum dicetak',
                    style: TextStyle(color: AppColors.outline, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.outline),
                  onTap: () => _showReceiptPreview(context),
                ),
              ],
            ),
            const Gap(AppSpacing.lg),

            // ── Tentang ────────────────────────────────────────────────
            _SectionHeader(
              icon: Icons.info_outline,
              title: 'Tentang Aplikasi',
            ),
            _SettingsCard(
              children: [
                _InfoRow(label: 'Versi Aplikasi', value: '1.0.0'),
                const Divider(height: 1),
                _InfoRow(label: 'Framework', value: 'Flutter'),
                const Divider(height: 1),
                _InfoRow(label: 'Backend', value: 'Firebase Firestore'),
                const Divider(height: 1),
                _InfoRow(label: 'Hosting', value: 'Vercel (Flutter Web)'),
              ],
            ),
            const Gap(AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Future<void> _saveSettings() async {
    final updated = ref.read(appSettingsProvider).copyWith(
      businessName: _businessNameCtrl.text,
      businessAddress: _addressCtrl.text,
      ownerWhatsApp: _waCtrl.text,
    );
    // Update Riverpod state (in-memory)
    ref.read(appSettingsProvider.notifier).update(updated);
    // Persist to local storage (survives restart)
    await SettingsStorage.saveAll(
      businessName: updated.businessName,
      businessAddress: updated.businessAddress,
      ownerWhatsApp: updated.ownerWhatsApp,
      autoPrint: updated.autoPrintReceipt,
      printerType: updated.printerType,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengaturan berhasil disimpan'),
          backgroundColor: AppColors.primaryContainer,
        ),
      );
    }
  }

  Future<void> _scanDevices() async {
    setState(() => _isScanning = true);
    try {
      final devices = await _printerService.scanDevices();
      setState(() => _devices = devices);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error scan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _connectPrinter(BluetoothDevice device) async {
    try {
      await _printerService.connectPrinter(device);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terhubung ke ${device.name}'),
            backgroundColor: AppColors.primaryContainer,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal connect: $e')),
        );
      }
    }
  }

  Future<void> _testPrint() async {
    try {
      await _printerService.testPrint();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test cetak berhasil!'),
            backgroundColor: AppColors.primaryContainer,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal test cetak: $e'),
            backgroundColor: AppColors.errorContainer,
          ),
        );
      }
    }
  }

  void _showReceiptPreview(BuildContext context) {
    final settings = ref.read(appSettingsProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Preview Struk',
                style: Theme.of(context).textTheme.titleLarge),
            const Gap(AppSpacing.md),
            Container(
              width: 200,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                    color: Colors.black, fontSize: 11, fontFamily: 'Courier'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(settings.businessName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 14),
                        textAlign: TextAlign.center),
                    Text('POS System', textAlign: TextAlign.center),
                    Text(settings.businessAddress,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10)),
                    const Divider(color: Colors.black),
                    const Text('No. Struk : KPO-20240524-001'),
                    const Text('Tgl       : 24 Mei 2024 09:30'),
                    const Text('Metode    : Tunai'),
                    const Divider(color: Colors.black),
                    const Text('Iced Latte'),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('  2 x Rp 25.000'),
                        Text('Rp 50.000'),
                      ],
                    ),
                    const Divider(color: Colors.black),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Rp 50.000', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Text('================================'),
                    const Text('Terima kasih telah berkunjung!',
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  const _SectionHeader({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const Gap(8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.onSurfaceVariant, fontSize: 14)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                  fontSize: 14)),
        ],
      ),
    );
  }
}
