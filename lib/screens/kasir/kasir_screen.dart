import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import '../../providers/app_providers.dart';
import '../../models/menu_item.dart';
import '../../models/transaction.dart';
import '../../utils/app_theme.dart';
import '../../utils/formatters.dart';


class KasirScreen extends ConsumerStatefulWidget {
  const KasirScreen({super.key});

  @override
  ConsumerState<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends ConsumerState<KasirScreen> {
  String _selectedKategori = 'Semua';
  bool _isProcessing = false;

  final List<String> _kategoris = [
    'Semua', 'Authentic', 'Moodboster', 'Kopi Susu', 'Rokusi'
  ];

  @override
  Widget build(BuildContext context) {
    final activeShift = ref.watch(activeShiftProvider).value;

    // Guard: Redirect ke shift jika tidak ada shift aktif
    if (activeShift == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text('Shift Belum Dibuka'),
            content: const Text(
              'Anda harus membuka shift terlebih dahulu untuk dapat menggunakan Kasir.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  context.go('/shift');
                },
                child: const Text('Buka Shift'),
              ),
            ],
          ),
        );
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchMenu(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Kategori Filter
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              itemCount: _kategoris.length,
              separatorBuilder: (_, __) => const Gap(8),
              itemBuilder: (context, i) {
                final kategori = _kategoris[i];
                final isSelected = kategori == _selectedKategori;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedKategori = kategori),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryContainer
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryContainer
                            : AppColors.outlineVariant,
                      ),
                    ),
                    child: Text(
                      kategori,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.onSurfaceVariant,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const Gap(8),

          // Menu List + Cart (split view)
          Expanded(
            child: Row(
              children: [
                // Menu List (left/full on mobile)
                Expanded(
                  flex: 3,
                  child: _MenuList(
                    kategori: _selectedKategori,
                    onAddItem: (menu) {
                      ref.read(cartProvider.notifier).addItem(menu);
                    },
                  ),
                ),

                // Cart Panel (right on wide screens)
                if (MediaQuery.of(context).size.width > 720)
                  Container(
                    width: 320,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLow,
                      border: Border(
                        left: BorderSide(
                          color: AppColors.outlineVariant,
                        ),
                      ),
                    ),
                    child: _CartPanel(
                      shift: activeShift,
                      isProcessing: _isProcessing,
                      onProcessing: (v) => setState(() => _isProcessing = v),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),

      // Mobile Cart FAB
      floatingActionButton:
          MediaQuery.of(context).size.width <= 720
              ? _CartFAB(
                  onTap: () => _showCartSheet(context, activeShift),
                )
              : null,
    );
  }

  void _showSearchMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SearchMenuSheet(
        onAddItem: (menu) => ref.read(cartProvider.notifier).addItem(menu),
      ),
    );
  }

  void _showCartSheet(BuildContext context, dynamic shift) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => _CartPanel(
          shift: shift,
          isProcessing: _isProcessing,
          onProcessing: (v) => setState(() => _isProcessing = v),
          scrollController: controller,
        ),
      ),
    );
  }
}

class _MenuList extends ConsumerWidget {
  final String kategori;
  final Function(MenuItem) onAddItem;

  const _MenuList({required this.kategori, required this.onAddItem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(menuItemsProvider(kategori));
    final cart = ref.watch(cartProvider);

    return menuAsync.when(
      data: (menus) {
        if (menus.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.coffee_outlined,
                    size: 56, color: AppColors.outline),
                const Gap(AppSpacing.sm),
                Text(
                  'Tidak ada menu di kategori ini',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: menus.length,
          separatorBuilder: (_, __) => const Gap(AppSpacing.sm),
          itemBuilder: (context, i) {
            final menu = menus[i];
            final cartItem = cart.firstWhere(
              (c) => c.menuId == menu.id,
              orElse: () => CartItem(
                menuId: '',
                namaMenu: '',
                hargaSatuan: 0,
                kuantitas: 0,
              ),
            );
            final qty = cartItem.menuId.isEmpty ? 0 : cartItem.kuantitas;

            return _MenuListItem(
              menu: menu,
              qty: qty,
              onAdd: () => onAddItem(menu),
              onRemove: () => ref.read(cartProvider.notifier).removeItem(menu.id),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text('Error: $e',
            style: const TextStyle(color: AppColors.error)),
      ),
    );
  }
}

class _MenuListItem extends StatelessWidget {
  final MenuItem menu;
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _MenuListItem({
    required this.menu,
    required this.qty,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: qty > 0
            ? AppColors.primaryContainer.withValues(alpha: 0.15)
            : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: qty > 0
              ? AppColors.primaryContainer
              : AppColors.primaryContainer.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // Menu Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: menu.imageUrl != null
                ? Image.network(
                    menu.imageUrl!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _MenuPlaceholder(),
                  )
                : _MenuPlaceholder(),
          ),
          const Gap(AppSpacing.md),

          // Menu Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (menu.hasLabel)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      menu.label,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                Text(
                  menu.namaMenu,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  menu.kategori,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Gap(4),
                Text(
                  CurrencyFormatter.format(menu.harga),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),

          // Quantity Controls
          qty == 0
              ? IconButton.filled(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(36, 36),
                  ),
                )
              : Row(
                  children: [
                    IconButton(
                      onPressed: onRemove,
                      icon: const Icon(Icons.remove),
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(32, 32),
                      ),
                    ),
                    Container(
                      width: 28,
                      alignment: Alignment.center,
                      child: Text(
                        qty.toString(),
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                    ),
                    IconButton(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add),
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(32, 32),
                      ),
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}

class _MenuPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.coffee, color: AppColors.outline, size: 24),
    );
  }
}

class _CartPanel extends ConsumerStatefulWidget {
  final dynamic shift;
  final bool isProcessing;
  final Function(bool) onProcessing;
  final ScrollController? scrollController;

  const _CartPanel({
    required this.shift,
    required this.isProcessing,
    required this.onProcessing,
    this.scrollController,
  });

  @override
  ConsumerState<_CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends ConsumerState<_CartPanel> {
  MetodeBayar _metodeBayar = MetodeBayar.tunai;
  final _jumlahBayarController = TextEditingController();

  @override
  void dispose() {
    _jumlahBayarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);

    return Column(
      children: [
        // Cart Header
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Text(
                'Pesanan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              if (cart.isNotEmpty)
                TextButton.icon(
                  onPressed: () {
                    ref.read(cartProvider.notifier).clearCart();
                  },
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Hapus Semua'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Cart Items
        Expanded(
          child: cart.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.shopping_cart_outlined,
                          size: 56, color: AppColors.outline),
                      const Gap(AppSpacing.sm),
                      Text(
                        'Keranjang kosong',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: AppColors.outline),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  controller: widget.scrollController,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  itemCount: cart.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = cart[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: 4),
                      title: Text(item.namaMenu,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${item.kuantitas} x ${CurrencyFormatter.format(item.hargaSatuan)}',
                        style: const TextStyle(color: AppColors.onSurfaceVariant),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            CurrencyFormatter.format(item.subtotal),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Gap(4),
                          GestureDetector(
                            onTap: () => ref
                                .read(cartProvider.notifier)
                                .deleteItem(item.menuId),
                            child: const Icon(Icons.close,
                                size: 16, color: AppColors.outline),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Payment Section
        if (cart.isNotEmpty) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Total
                Row(
                  children: [
                    Text('Total',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      CurrencyFormatter.format(total),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                const Gap(AppSpacing.md),

                // Metode Bayar
                Text(
                  'Metode Pembayaran',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Gap(8),
                Row(
                  children: [
                    Expanded(
                      child: _PaymentMethodChip(
                        label: 'Tunai',
                        icon: Icons.payments_outlined,
                        isSelected:
                            _metodeBayar == MetodeBayar.tunai,
                        onTap: () => setState(
                            () => _metodeBayar = MetodeBayar.tunai),
                      ),
                    ),
                    const Gap(8),
                    Expanded(
                      child: _PaymentMethodChip(
                        label: 'QRIS',
                        icon: Icons.qr_code_scanner,
                        isSelected:
                            _metodeBayar == MetodeBayar.qris,
                        onTap: () => setState(
                            () => _metodeBayar = MetodeBayar.qris),
                      ),
                    ),
                  ],
                ),

                // Input jumlah bayar (untuk tunai)
                if (_metodeBayar == MetodeBayar.tunai) ...[
                  const Gap(AppSpacing.sm),
                  TextField(
                    controller: _jumlahBayarController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Jumlah Bayar',
                      prefixText: 'Rp ',
                      hintText: total.toStringAsFixed(0),
                    ),
                    onChanged: (v) => setState(() {}),
                  ),
                  if (_jumlahBayarController.text.isNotEmpty) ...[
                    const Gap(4),
                    Builder(builder: (context) {
                      final bayar = double.tryParse(
                              _jumlahBayarController.text
                                  .replaceAll('.', '')
                                  .replaceAll(',', '')) ??
                          0;
                      final kembalian = bayar - total;
                      return Row(
                        children: [
                          Text('Kembalian: ',
                              style: Theme.of(context).textTheme.bodyMedium),
                          Text(
                            CurrencyFormatter.format(
                                kembalian > 0 ? kembalian : 0),
                            style: TextStyle(
                              color: kembalian < 0
                                  ? AppColors.error
                                  : AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ],

                const Gap(AppSpacing.md),

                // Bayar Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        widget.isProcessing ? null : () => _prosesBayar(total),
                    icon: widget.isProcessing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _metodeBayar == MetodeBayar.tunai
                                ? Icons.payments
                                : Icons.qr_code_scanner,
                          ),
                    label: Text(
                      widget.isProcessing
                          ? 'Memproses...'
                          : 'Bayar ${CurrencyFormatter.format(total)}',
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _prosesBayar(double total) async {
    if (widget.shift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buka shift terlebih dahulu!'),
          backgroundColor: AppColors.errorContainer,
        ),
      );
      return;
    }

    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;

    widget.onProcessing(true);
    try {
      final txService = ref.read(transactionServiceProvider);
      final settings = ref.read(appSettingsProvider);

      if (_metodeBayar == MetodeBayar.tunai) {
        final jumlahBayar = double.tryParse(
                _jumlahBayarController.text
                    .replaceAll('.', '')
                    .replaceAll(',', '')) ??
            total;

        if (jumlahBayar < total) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Jumlah bayar kurang dari total!'),
              backgroundColor: AppColors.errorContainer,
            ),
          );
          return;
        }

        await txService.processCashPayment(
          cart: cart,
          jumlahBayar: jumlahBayar,
          shift: widget.shift,
        );
      } else {
        await txService.processQrisPayment(
          cart: cart,
          shift: widget.shift,
          ownerWhatsApp: settings.ownerWhatsApp,
        );
      }

      ref.read(cartProvider.notifier).clearCart();
      _jumlahBayarController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil! Struk sedang dicetak.'),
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
      widget.onProcessing(false);
    }
  }
}

class _PaymentMethodChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentMethodChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryContainer
                : AppColors.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color:
                    isSelected ? AppColors.primary : AppColors.onSurfaceVariant),
            const Gap(6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartFAB extends ConsumerWidget {
  final VoidCallback onTap;
  const _CartFAB({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(cartItemCountProvider);
    final total = ref.watch(cartTotalProvider);

    if (count == 0) return const SizedBox.shrink();

    return FloatingActionButton.extended(
      onPressed: onTap,
      backgroundColor: AppColors.primaryContainer,
      foregroundColor: AppColors.primary,
      icon: Badge(
        label: Text(count.toString()),
        child: const Icon(Icons.shopping_cart),
      ),
      label: Text(CurrencyFormatter.format(total)),
    );
  }
}

class _SearchMenuSheet extends ConsumerStatefulWidget {
  final Function(MenuItem) onAddItem;
  const _SearchMenuSheet({required this.onAddItem});

  @override
  ConsumerState<_SearchMenuSheet> createState() => _SearchMenuSheetState();
}

class _SearchMenuSheetState extends ConsumerState<_SearchMenuSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allMenuAsync = ref.watch(allMenuItemsProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Cari menu...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Flexible(
          child: allMenuAsync.when(
            data: (menus) {
              final filtered = _query.isEmpty
                  ? menus
                  : menus
                      .where((m) => m.namaMenu
                          .toLowerCase()
                          .contains(_query.toLowerCase()))
                      .toList();
              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Menu tidak ditemukan',
                      style: TextStyle(color: AppColors.outline),
                    ),
                  ),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final menu = filtered[i];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 4),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: menu.imageUrl != null
                          ? Image.network(
                              menu.imageUrl!,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 48,
                                height: 48,
                                color: AppColors.surfaceHigh,
                                child: const Icon(Icons.coffee,
                                    color: AppColors.outline, size: 20),
                              ),
                            )
                          : Container(
                              width: 48,
                              height: 48,
                              color: AppColors.surfaceHigh,
                              child: const Icon(Icons.coffee,
                                  color: AppColors.outline, size: 20),
                            ),
                    ),
                    title: Text(menu.namaMenu,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(menu.kategori),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          CurrencyFormatter.format(menu.harga),
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700),
                        ),
                        const Gap(8),
                        IconButton.filled(
                          onPressed: () {
                            widget.onAddItem(menu);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.add, size: 18),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.primaryContainer,
                            foregroundColor: AppColors.primary,
                            minimumSize: const Size(32, 32),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Center(child: Text('Error: $e')),
          ),
        ),
        const Gap(AppSpacing.md),
      ],
    );
  }
}
