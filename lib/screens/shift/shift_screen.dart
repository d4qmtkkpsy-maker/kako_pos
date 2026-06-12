import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../providers/app_providers.dart';
import '../../models/shift.dart';
import '../../utils/app_theme.dart';
import '../../utils/formatters.dart';

class ShiftScreen extends ConsumerWidget {
  const ShiftScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeShift = ref.watch(activeShiftProvider);
    final shiftHistory = ref.watch(shiftHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manajemen Shift')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Active Shift Card
            activeShift.when(
              data: (shift) => shift != null
                  ? _ActiveShiftCard(shift: shift)
                  : _OpenShiftCard(),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
            ),
            const Gap(AppSpacing.lg),

            // Shift History
            Text(
              'Riwayat Shift',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Gap(AppSpacing.sm),
            shiftHistory.when(
              data: (shifts) => shifts.isEmpty
                  ? Center(
                      child: Text(
                        'Belum ada riwayat shift',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.outline),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: shifts.length,
                      separatorBuilder: (_, __) => const Gap(AppSpacing.sm),
                      itemBuilder: (context, i) =>
                          _ShiftHistoryCard(shift: shifts[i]),
                    ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveShiftCard extends ConsumerWidget {
  final Shift shift;
  const _ActiveShiftCard({required this.shift});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = DateTime.now().difference(shift.waktuBuka);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.primaryContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const Gap(8),
              Text(
                shift.jenisShift,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(
                  'AKTIF',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          Row(
            children: [
              _ShiftStat(
                label: 'Dibuka',
                value: DateFormatter.formatTime(shift.waktuBuka),
                icon: Icons.login,
              ),
              const Gap(AppSpacing.md),
              _ShiftStat(
                label: 'Durasi',
                value: '${hours}j ${minutes}m',
                icon: Icons.timer_outlined,
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          const Divider(height: 1),
          const Gap(AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ShiftStat(
                  label: 'Modal Awal',
                  value: CurrencyFormatter.format(shift.modalAwal),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              Expanded(
                child: _ShiftStat(
                  label: 'Tunai Masuk',
                  value: CurrencyFormatter.format(shift.pendapatanTunai),
                  icon: Icons.payments_outlined,
                  valueColor: AppColors.cashColor,
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _ShiftStat(
                  label: 'QRIS Masuk',
                  value: CurrencyFormatter.format(shift.pendapatanQris),
                  icon: Icons.qr_code_scanner,
                  valueColor: AppColors.qrisColor,
                ),
              ),
              Expanded(
                child: _ShiftStat(
                  label: 'Pengeluaran',
                  value: CurrencyFormatter.format(shift.pengeluaranHarian),
                  icon: Icons.remove_circle_outline,
                  valueColor: AppColors.error,
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                const Icon(Icons.calculate_outlined,
                    color: AppColors.primary, size: 18),
                const Gap(8),
                Text(
                  'Modal + Tunai - Pengeluaran',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Spacer(),
                Text(
                  CurrencyFormatter.format(shift.pendapatanBersih),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
          const Gap(AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showAddExpenseDialog(context, ref),
              icon: const Icon(Icons.remove_circle_outline),
              label: const Text('Tambah Pengeluaran'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const Gap(AppSpacing.sm),
          _ExpenseLogList(shiftId: shift.id),
          const Gap(AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: _CloseShiftButton(shift: shift),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    final keteranganController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Tambah Pengeluaran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'Catat pengeluaran operasional (belanja bahan, dll) selama shift ini.'),
            const Gap(AppSpacing.md),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Jumlah Pengeluaran',
                prefixText: 'Rp ',
                hintText: 'Contoh: 50000',
              ),
            ),
            const Gap(AppSpacing.sm),
            TextField(
              controller: keteranganController,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
                hintText: 'Contoh: Beli gula',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(
                      controller.text.replaceAll('.', '').replaceAll(',', '')) ??
                  0;
              if (amount <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Masukkan jumlah pengeluaran yang valid'),
                    backgroundColor: AppColors.errorContainer,
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext);
              try {
                await ref.read(shiftServiceProvider).addExpense(
                      shiftId: shift.id,
                      amount: amount,
                      keterangan: keteranganController.text.trim(),
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'Pengeluaran ${CurrencyFormatter.format(amount)} ditambahkan'),
                      backgroundColor: AppColors.primaryContainer,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.errorContainer,
                    ),
                  );
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _CloseShiftButton extends ConsumerWidget {
  final Shift shift;
  const _CloseShiftButton({required this.shift});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: () => _showCloseShiftDialog(context, ref),
      icon: const Icon(Icons.logout),
      label: const Text('Tutup Shift'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.error,
        side: const BorderSide(color: AppColors.error),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }

  void _showCloseShiftDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Tutup Shift?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Anda yakin ingin menutup shift ini? Pastikan uang fisik sesuai dengan kalkulasi:',
            ),
            const Gap(AppSpacing.sm),
            Text(
              'Modal + Tunai - Pengeluaran\n= ${CurrencyFormatter.format(shift.pendapatanBersih)}',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ref.read(shiftServiceProvider).closeShift(shift.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Shift berhasil ditutup!'),
                      backgroundColor: AppColors.primaryContainer,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.errorContainer,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorContainer,
              foregroundColor: AppColors.error,
            ),
            child: const Text('Tutup Shift'),
          ),
        ],
      ),
    );
  }
}

class _OpenShiftCard extends ConsumerStatefulWidget {
  @override
  ConsumerState<_OpenShiftCard> createState() => _OpenShiftCardState();
}

class _OpenShiftCardState extends ConsumerState<_OpenShiftCard> {
  JenisShift _jenisShift = JenisShift.pagi;
  final _modalController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _modalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Buka Shift Baru',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const Gap(4),
          Text(
            'Pilih jenis shift dan masukkan modal awal.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const Gap(AppSpacing.lg),

          // Pilih jenis shift
          Text('Jenis Shift', style: Theme.of(context).textTheme.bodyMedium),
          const Gap(8),
          Row(
            children: JenisShift.values
                .map((jenis) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                            right: jenis == JenisShift.pagi ? 8 : 0),
                        child: _ShiftTypeChip(
                          jenis: jenis,
                          isSelected: _jenisShift == jenis,
                          onTap: () => setState(() => _jenisShift = jenis),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const Gap(AppSpacing.md),

          // Modal awal
          TextField(
            controller: _modalController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Modal Awal',
              prefixText: 'Rp ',
              hintText: 'Contoh: 500000',
            ),
          ),
          const Gap(AppSpacing.lg),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _bukaShift,
              icon: _isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login),
              label: Text(
                  _isLoading ? 'Membuka Shift...' : 'Buka ${_jenisShift.label}'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _bukaShift() async {
    final modal =
        double.tryParse(_modalController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;

    if (modal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan modal awal yang valid'),
          backgroundColor: AppColors.errorContainer,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(shiftServiceProvider).openShift(
            jenisShift: _jenisShift,
            modalAwal: modal,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Shift berhasil dibuka! Kasir siap digunakan.'),
            backgroundColor: AppColors.primaryContainer,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.errorContainer,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _ShiftTypeChip extends StatelessWidget {
  final JenisShift jenis;
  final bool isSelected;
  final VoidCallback onTap;

  const _ShiftTypeChip({
    required this.jenis,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.primaryContainer : AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.5)
                : AppColors.outlineVariant,
          ),
        ),
        child: Column(
          children: [
            Icon(
              jenis == JenisShift.pagi ? Icons.wb_sunny : Icons.nights_stay,
              color: isSelected ? AppColors.primary : AppColors.outline,
            ),
            const Gap(4),
            Text(
              jenis.label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
            Text(
              '${jenis.jamMulai} - ${jenis.jamSelesai}',
              style: TextStyle(
                color: AppColors.outline,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _ShiftStat({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.outline),
        const Gap(6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                  color: AppColors.outline, fontSize: 11),
            ),
            Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppColors.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShiftHistoryCard extends StatelessWidget {
  final Shift shift;
  const _ShiftHistoryCard({required this.shift});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                shift.jenisShift,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Gap(8),
              if (!shift.isActive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: const Text(
                    'TUTUP',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Spacer(),
              Text(
                DateFormatter.formatShort(shift.waktuBuka),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const Gap(8),
          Row(
            children: [
              Text(
                'Total: ${CurrencyFormatter.format(shift.totalPendapatan)}',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Bersih: ${CurrencyFormatter.format(shift.pendapatanBersih)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpenseLogList extends ConsumerWidget {
  final String shiftId;
  const _ExpenseLogList({required this.shiftId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesStream = ref.watch(shiftServiceProvider).streamExpenses(shiftId);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: expensesStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        final expenses = snapshot.data!;

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat Pengeluaran',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Gap(AppSpacing.sm),
              ...expenses.map((e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.remove_circle_outline,
                            size: 14, color: AppColors.error),
                        const Gap(8),
                        Expanded(
                          child: Text(
                            (e['keterangan'] as String).isEmpty
                                ? 'Tanpa keterangan'
                                : e['keterangan'] as String,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          DateFormatter.formatTime(e['waktu'] as DateTime),
                          style: const TextStyle(
                              color: AppColors.outline, fontSize: 11),
                        ),
                        const Gap(8),
                        Text(
                          CurrencyFormatter.format(e['amount'] as double),
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }
}
