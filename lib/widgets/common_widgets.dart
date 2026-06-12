import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

// ─── LOADING OVERLAY ────────────────────────────────────────────────────────
class LoadingOverlay extends StatelessWidget {
  final String? message;
  const LoadingOverlay({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 32,
            vertical: 24,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              if (message != null) ...[
                const Gap(AppSpacing.md),
                Text(
                  message!,
                  style: const TextStyle(color: AppColors.onSurface),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ─── EMPTY STATE ────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.outlineVariant,
                ),
              ),
              child: Icon(icon, size: 36, color: AppColors.outline),
            ),
            const Gap(AppSpacing.md),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const Gap(AppSpacing.xs),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const Gap(AppSpacing.lg),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── STAT CARD ──────────────────────────────────────────────────────────────
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final String? subtitle;
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? AppColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const Spacer(),
                if (onTap != null)
                  Icon(Icons.chevron_right,
                      size: 18, color: AppColors.outline),
              ],
            ),
            const Gap(AppSpacing.sm),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Gap(2),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            if (subtitle != null) ...[
              const Gap(2),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── CONFIRM DIALOG ─────────────────────────────────────────────────────────
Future<bool?> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String content,
  String confirmLabel = 'Ya',
  String cancelLabel = 'Batal',
  bool isDanger = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      title: Text(title),
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: isDanger
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppColors.errorContainer,
                  foregroundColor: AppColors.error,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

// ─── SNACKBAR HELPERS ───────────────────────────────────────────────────────
void showSuccessSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle_outline,
              color: AppColors.primary, size: 18),
          const Gap(8),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: AppColors.primaryContainer,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
  );
}

void showErrorSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const Gap(8),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: AppColors.errorContainer,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
  );
}

// ─── CURRENCY INPUT FORMATTER ────────────────────────────────────────────────
class RupiahInputFormatter {
  /// Membersihkan dan mengkonversi input string ke double
  static double parse(String value) {
    final clean = value
        .replaceAll('Rp', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '');
    return double.tryParse(clean) ?? 0;
  }
}

// ─── LABEL BADGE ────────────────────────────────────────────────────────────
class LabelBadge extends StatelessWidget {
  final String label;
  const LabelBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer.withOpacity(0.6),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, size: 9, color: AppColors.primary),
          const Gap(2),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SHIFT STATUS BANNER ─────────────────────────────────────────────────────
class ShiftStatusBanner extends StatelessWidget {
  final bool isActive;
  final String? shiftName;
  final VoidCallback? onTap;

  const ShiftStatusBanner({
    super.key,
    required this.isActive,
    this.shiftName,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryContainer.withOpacity(0.3)
              : AppColors.errorContainer.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isActive
                ? AppColors.primaryContainer
                : AppColors.error.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.error,
                shape: BoxShape.circle,
              ),
            ),
            const Gap(8),
            Text(
              isActive
                  ? '${shiftName ?? 'Shift'} – Aktif'
                  : 'Shift belum dibuka',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color:
                        isActive ? AppColors.primary : AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (onTap != null) ...[
              const Spacer(),
              Icon(
                Icons.chevron_right,
                size: 16,
                color: isActive ? AppColors.primary : AppColors.error,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── PRICE TAG ──────────────────────────────────────────────────────────────
class PriceTag extends StatelessWidget {
  final double price;
  final double? fontSize;
  final Color? color;

  const PriceTag({
    super.key,
    required this.price,
    this.fontSize,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      CurrencyFormatter.format(price),
      style: TextStyle(
        color: color ?? AppColors.primary,
        fontSize: fontSize ?? 15,
        fontWeight: FontWeight.w800,
        fontFamily: 'Manrope',
      ),
    );
  }
}

// ─── CATEGORY CHIP ──────────────────────────────────────────────────────────
class CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? AppColors.primary
                : AppColors.onSurfaceVariant,
            fontWeight:
                isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ─── SECTION HEADER ─────────────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (actionLabel != null && onAction != null) ...[
          const Spacer(),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        ],
      ],
    );
  }
}

// ─── PAYMENT METHOD INDICATOR ────────────────────────────────────────────────
class PaymentMethodBadge extends StatelessWidget {
  final String method;
  const PaymentMethodBadge({super.key, required this.method});

  @override
  Widget build(BuildContext context) {
    final isQris = method == 'QRIS';
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isQris
            ? AppColors.qrisColor.withOpacity(0.12)
            : AppColors.cashColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isQris
              ? AppColors.qrisColor.withOpacity(0.3)
              : AppColors.cashColor.withOpacity(0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isQris ? Icons.qr_code_scanner : Icons.payments_outlined,
            size: 12,
            color: isQris ? AppColors.qrisColor : AppColors.cashColor,
          ),
          const Gap(4),
          Text(
            method,
            style: TextStyle(
              color: isQris ? AppColors.qrisColor : AppColors.cashColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
