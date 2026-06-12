import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../providers/app_providers.dart';
import '../../models/transaction.dart';
import '../../services/pdf_export_service.dart';
import '../../utils/app_theme.dart';
import '../../utils/formatters.dart';

class LaporanScreen extends ConsumerStatefulWidget {
  const LaporanScreen({super.key});

  @override
  ConsumerState<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends ConsumerState<LaporanScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider(_selectedDate));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Transaksi'),
        actions: [
          // ── PDF Export Button ──────────────────────────────────────────
          txAsync.whenOrNull(
            data: (txs) {
              final active = txs.where((t) => !t.isDihapus).toList();
              return IconButton(
                tooltip: 'Export PDF',
                icon: _isExporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined),
                onPressed: _isExporting || active.isEmpty
                    ? null
                    : () => _exportPdf(txs),
              );
            },
          ) ?? const SizedBox.shrink(),
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            onPressed: () => _pickDate(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Date Selector
          _DateHeader(
            date: _selectedDate,
            onTap: () => _pickDate(context),
          ),

          // Summary Bar
          txAsync.when(
            data: (txs) => _SummaryBar(transactions: txs),
            loading: () => const SizedBox(height: 72),
            error: (_, __) => const SizedBox.shrink(),
          ),

          const Divider(height: 1),

          // Transaction List
          Expanded(
            child: txAsync.when(
              data: (txs) {
                final active =
                    txs.where((t) => !t.isDihapus).toList();
                if (active.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.receipt_long_outlined,
                            size: 64, color: AppColors.outline),
                        const Gap(AppSpacing.md),
                        Text(
                          'Tidak ada transaksi pada tanggal ini',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.outline),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: active.length,
                  separatorBuilder: (_, __) => const Gap(AppSpacing.sm),
                  itemBuilder: (ctx, i) => _TransactionCard(
                    transaction: active[i],
                    onEdit: () =>
                        _showEditDialog(context, active[i]),
                    onDelete: () =>
                        _confirmDelete(context, active[i]),
                    onReprint: () => _reprint(active[i]),
                  ),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: AppColors.onPrimary,
            surface: AppColors.surface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _showEditDialog(BuildContext context, Transaction tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditTransactionSheet(transaction: tx),
    );
  }

  void _confirmDelete(BuildContext context, Transaction tx) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus transaksi #${tx.nomorStruk}? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref
                  .read(transactionServiceProvider)
                  .deleteTransaction(tx.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Transaksi berhasil dihapus'),
                    backgroundColor: AppColors.primaryContainer,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorContainer,
              foregroundColor: AppColors.error,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Future<void> _reprint(Transaction tx) async {
    try {
      await ref.read(transactionServiceProvider).reprintReceipt(tx.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Struk sedang dicetak ulang...'),
            backgroundColor: AppColors.primaryContainer,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cetak: $e'),
            backgroundColor: AppColors.errorContainer,
          ),
        );
      }
    }
  }

  // ── PDF Export ─────────────────────────────────────────────────────
  Future<void> _exportPdf(List<Transaction> transactions) async {
    setState(() => _isExporting = true);
    try {
      final settings = ref.read(appSettingsProvider);
      await PdfExportService.exportDailyReport(
        date: _selectedDate,
        transactions: transactions,
        businessName: settings.businessName,
        businessAddress: settings.businessAddress,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat PDF: $e'),
            backgroundColor: AppColors.errorContainer,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
}

class _DateHeader extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;
  const _DateHeader({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(date, DateTime.now());
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                size: 16, color: AppColors.primary),
            const Gap(8),
            Text(
              isToday
                  ? 'Hari ini, ${DateFormatter.formatShort(date)}'
                  : DateFormatter.formatDate(date),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const Gap(4),
            const Icon(Icons.keyboard_arrow_down,
                size: 18, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final List<Transaction> transactions;
  const _SummaryBar({required this.transactions});

  @override
  Widget build(BuildContext context) {
    final active = transactions.where((t) => !t.isDihapus).toList();
    final totalAll = active.fold(0.0, (s, t) => s + t.totalPembayaran);
    final totalTunai = active
        .where((t) => t.isTunai)
        .fold(0.0, (s, t) => s + t.totalPembayaran);
    final totalQris = active
        .where((t) => t.isQris)
        .fold(0.0, (s, t) => s + t.totalPembayaran);

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      color: AppColors.surface,
      child: Row(
        children: [
          _SumStat(
            label: 'Total',
            value: CurrencyFormatter.compact(totalAll),
            color: AppColors.primary,
          ),
          const _Divider(),
          _SumStat(
            label: 'Tunai (${active.where((t) => t.isTunai).length})',
            value: CurrencyFormatter.compact(totalTunai),
            color: AppColors.cashColor,
          ),
          const _Divider(),
          _SumStat(
            label: 'QRIS (${active.where((t) => t.isQris).length})',
            value: CurrencyFormatter.compact(totalQris),
            color: AppColors.qrisColor,
          ),
          const _Divider(),
          _SumStat(
            label: 'Transaksi',
            value: active.length.toString(),
            color: AppColors.onSurface,
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 32,
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        color: AppColors.outlineVariant,
      );
}

class _SumStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SumStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.outline,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReprint;

  const _TransactionCard({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
    required this.onReprint,
  });

  @override
  Widget build(BuildContext context) {
    final isQris = transaction.isQris;
    final isDiedit = transaction.status == StatusTransaksi.diedit.label;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isQris
                        ? AppColors.qrisColor.withOpacity(0.15)
                        : AppColors.cashColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    isQris ? Icons.qr_code_scanner : Icons.payments_outlined,
                    size: 18,
                    color:
                        isQris ? AppColors.qrisColor : AppColors.cashColor,
                  ),
                ),
                const Gap(AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            transaction.nomorStruk,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (isDiedit) ...[
                            const Gap(6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.warning.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'DIEDIT',
                                style: TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        DateFormatter.formatFull(
                            transaction.waktuTransaksi),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Text(
                  CurrencyFormatter.format(transaction.totalPembayaran),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),

          // Items
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Column(
              children: transaction.items
                  .map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(
                              '${item.kuantitas}x',
                              style: const TextStyle(
                                color: AppColors.outline,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Gap(6),
                            Expanded(
                              child: Text(
                                item.namaMenu,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(item.subtotal),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ),

          // Actions
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm, vertical: 4),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: onReprint,
                  icon: const Icon(Icons.print_outlined, size: 16),
                  label: const Text('Cetak Ulang'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    textStyle:
                        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                    textStyle:
                        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Hapus'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    textStyle:
                        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditTransactionSheet extends ConsumerStatefulWidget {
  final Transaction transaction;
  const _EditTransactionSheet({required this.transaction});

  @override
  ConsumerState<_EditTransactionSheet> createState() =>
      _EditTransactionSheetState();
}

class _EditTransactionSheetState
    extends ConsumerState<_EditTransactionSheet> {
  late List<CartItem> _items;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _items = widget.transaction.items
        .map((d) => CartItem(
              menuId: d.menuId,
              namaMenu: d.namaMenu,
              hargaSatuan: d.hargaSatuan,
              kuantitas: d.kuantitas,
            ))
        .toList();
  }

  double get _total =>
      _items.fold(0.0, (s, i) => s + i.subtotal);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit Pesanan',
                style: Theme.of(context).textTheme.titleLarge),
            Text(
              'No. ${widget.transaction.nomorStruk}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const Gap(AppSpacing.md),
            ..._items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item.namaMenu),
                subtitle:
                    Text(CurrencyFormatter.format(item.hargaSatuan)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: () {
                        setState(() {
                          if (item.kuantitas > 1) {
                            _items[i] =
                                item.copyWith(kuantitas: item.kuantitas - 1);
                          } else {
                            _items.removeAt(i);
                          }
                        });
                      },
                    ),
                    Text(
                      item.kuantitas.toString(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () {
                        setState(() {
                          _items[i] =
                              item.copyWith(kuantitas: item.kuantitas + 1);
                        });
                      },
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            Row(
              children: [
                Text('Total Baru',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text(
                  CurrencyFormatter.format(_total),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
            const Gap(AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Simpan Perubahan & Cetak Ulang'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimal satu item diperlukan')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await ref.read(transactionServiceProvider).editTransaction(
            widget.transaction.id,
            newCart: _items,
            newTotal: _total,
          );
      await ref
          .read(transactionServiceProvider)
          .reprintReceipt(widget.transaction.id);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pesanan diperbarui dan struk dicetak ulang'),
            backgroundColor: AppColors.primaryContainer,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
