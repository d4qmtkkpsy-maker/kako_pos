import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/shift.dart';
import '../../providers/app_providers.dart';
import '../../utils/app_theme.dart';
import '../../utils/formatters.dart';


class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Map<String, dynamic> _todayStats = {};
  bool _isLoadingStats = true;
  List<Map<String, dynamic>> _weeklySales = [];
  bool _isLoadingWeekly = true;

  @override
  void initState() {
    super.initState();
    _loadTodayStats();
    _loadWeeklySales();
  }

  Future<void> _loadWeeklySales() async {
    try {
      final data = await ref.read(shiftServiceProvider).getWeeklySales();
      if (mounted) {
        setState(() {
          _weeklySales = data;
          _isLoadingWeekly = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingWeekly = false);
    }
  }

  Future<void> _loadTodayStats() async {
    try {
      final stats = await ref.read(shiftServiceProvider).getTodayStats();
      if (mounted) {
        setState(() {
          _todayStats = stats;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeShift = ref.watch(activeShiftProvider);
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Selamat Pagi'
        : now.hour < 17
            ? 'Selamat Siang'
            : 'Selamat Sore';

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_loadTodayStats(), _loadWeeklySales()]);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppColors.background,
              title: Row(
                children: [
                  Text(
                    'KaKo Thai Tea POS',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const Spacer(),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryContainer,
                    child: const Icon(
                      Icons.person,
                      size: 20,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Shift Banner
                  activeShift.when(
                    data: (shift) => _ShiftBanner(shift: shift),
                    loading: () => const _ShiftBannerLoading(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                  const Gap(AppSpacing.md),

                  // Greeting
                  Text(
                    '$greeting, Kasir!',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const Gap(4),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: AppColors.outline,
                      ),
                      const Gap(6),
                      Text(
                        DateFormatter.formatDate(now),
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.outline),
                      ),
                    ],
                  ),
                  const Gap(AppSpacing.lg),

                  // Total Penjualan Card
                  _TotalPenjualanCard(
                    isLoading: _isLoadingStats,
                    total: (_todayStats['total_penjualan'] ?? 0).toDouble(),
                  ),
                  const Gap(AppSpacing.sm),

                  // Tunai & QRIS Cards
                  Row(
                    children: [
                      Expanded(
                        child: _PaymentMethodCard(
                          icon: Icons.payments_outlined,
                          label: 'TUNAI (CASH)',
                          amount: (_todayStats['total_tunai'] ?? 0).toDouble(),
                          count: _todayStats['jumlah_tunai'] ?? 0,
                          color: AppColors.cashColor,
                          isLoading: _isLoadingStats,
                        ),
                      ),
                      const Gap(AppSpacing.sm),
                      Expanded(
                        child: _PaymentMethodCard(
                          icon: Icons.qr_code_scanner,
                          label: 'QRIS & EDC',
                          amount: (_todayStats['total_qris'] ?? 0).toDouble(),
                          count: _todayStats['jumlah_qris'] ?? 0,
                          color: AppColors.qrisColor,
                          isLoading: _isLoadingStats,
                        ),
                      ),
                    ],
                  ),
                  const Gap(AppSpacing.lg),

                  // Grafik Penjualan Mingguan
                  Text(
                    'Penjualan 7 Hari Terakhir',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Gap(AppSpacing.sm),
                  _WeeklySalesChart(
                    isLoading: _isLoadingWeekly,
                    data: _weeklySales,
                  ),
                  const Gap(AppSpacing.lg),

                  // Aksi Cepat
                  Text(
                    'Aksi Cepat',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Gap(AppSpacing.sm),
                  _QuickActionGrid(activeShift: activeShift.value),
                  const Gap(AppSpacing.xxl),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShiftBanner extends StatelessWidget {
  final dynamic shift;
  const _ShiftBanner({this.shift});

  @override
  Widget build(BuildContext context) {
    if (shift == null) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.errorContainer.withOpacity(0.3),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: AppColors.error.withOpacity(0.4),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppColors.error, size: 18),
            const Gap(8),
            Expanded(
              child: Text(
                'Shift belum dibuka. Buka shift untuk mulai kasir.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withOpacity(0.4),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.primaryContainer),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.primary, size: 18),
          const Gap(8),
          Text(
            shift.jenisShift,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const Spacer(),
          Text(
            '${JenisShift.values.firstWhere((e) => e.label == shift.jenisShift, orElse: () => JenisShift.pagi).jamMulai} - ${JenisShift.values.firstWhere((e) => e.label == shift.jenisShift, orElse: () => JenisShift.pagi).jamSelesai}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _ShiftBannerLoading extends StatelessWidget {
  const _ShiftBannerLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    );
  }
}

class _TotalPenjualanCard extends StatelessWidget {
  final bool isLoading;
  final double total;
  const _TotalPenjualanCard({required this.isLoading, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total Penjualan',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.sm),
          isLoading
              ? Container(
                  height: 48,
                  width: 180,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                )
              : Text(
                  CurrencyFormatter.format(total),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        color: AppColors.primary,
                        fontSize: 36,
                      ),
                ),
          const Gap(AppSpacing.xs),
          Row(
            children: [
              const Icon(Icons.trending_up, color: AppColors.success, size: 16),
              const Gap(4),
              Text(
                '+12% dari kemarin',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.success,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double amount;
  final int count;
  final Color color;
  final bool isLoading;

  const _PaymentMethodCard({
    required this.icon,
    required this.label,
    required this.amount,
    required this.count,
    required this.color,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
            ],
          ),
          const Gap(AppSpacing.sm),
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const Gap(4),
          isLoading
              ? Container(
                  height: 22,
                  width: 90,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(4),
                  ),
                )
              : Text(
                  CurrencyFormatter.format(amount),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                ),
          Text(
            '$count Transaksi',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  final dynamic activeShift;
  const _QuickActionGrid({this.activeShift});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.point_of_sale,
                label: 'Buka Kasir',
                isPrimary: true,
                onTap: () {
                  if (activeShift == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Buka shift terlebih dahulu untuk mengakses kasir.'),
                        backgroundColor: AppColors.errorContainer,
                      ),
                    );
                  } else {
                    context.go('/kasir');
                  }
                },
              ),
            ),
            const Gap(AppSpacing.sm),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.receipt_long_outlined,
                label: 'Lihat Laporan',
                onTap: () => context.go('/laporan'),
              ),
            ),
          ],
        ),
        const Gap(AppSpacing.sm),
        _QuickActionButton(
          icon: Icons.schedule,
          label: 'Pengaturan Shift',
          onTap: () => context.go('/shift'),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isPrimary ? AppColors.primaryContainer : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: isPrimary
                  ? Colors.transparent
                  : AppColors.outlineVariant,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isPrimary ? AppColors.primary : AppColors.onSurfaceVariant,
                size: 24,
              ),
              const Gap(8),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isPrimary
                          ? AppColors.primary
                          : AppColors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
class _WeeklySalesChart extends StatelessWidget {
  final bool isLoading;
  final List<Map<String, dynamic>> data;

  const _WeeklySalesChart({required this.isLoading, required this.data});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        height: 180,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (data.isEmpty || data.every((d) => (d['total'] as double) == 0)) {
      return Container(
        height: 180,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: AppColors.primaryContainer.withOpacity(0.3),
          ),
        ),
        child: Center(
          child: Text(
            'Belum ada data penjualan minggu ini',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.outline),
          ),
        ),
      );
    }

    final maxValue = data
        .map((d) => d['total'] as double)
        .reduce((a, b) => a > b ? a : b);
    final maxY = maxValue <= 0 ? 100.0 : maxValue * 1.25;

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm, AppSpacing.lg, AppSpacing.sm, AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.primaryContainer.withOpacity(0.3),
        ),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              tooltipBgColor: AppColors.primaryContainer,
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final date = data[groupIndex]['date'] as DateTime;
                return BarTooltipItem(
                  '${DateFormatter.formatShort(date)}\n${CurrencyFormatter.format(rod.toY)}',
                  const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= data.length) return const SizedBox.shrink();
                  final date = data[i]['date'] as DateTime;
                  const hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      hari[date.weekday - 1],
                      style: const TextStyle(
                        color: AppColors.outline,
                        fontSize: 11,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(data.length, (i) {
            final total = data[i]['total'] as double;
            final isToday = i == data.length - 1;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: total,
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                  color: isToday
                      ? AppColors.primary
                      : AppColors.primaryContainer,
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
