import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/app_providers.dart';
import '../../models/menu_item.dart';
import '../../utils/app_theme.dart';
import '../../utils/formatters.dart';

class MenuManajemenScreen extends ConsumerStatefulWidget {
  const MenuManajemenScreen({super.key});

  @override
  ConsumerState<MenuManajemenScreen> createState() =>
      _MenuManajemenScreenState();
}

class _MenuManajemenScreenState extends ConsumerState<MenuManajemenScreen> {
  String _selectedKategori = 'Semua';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<String> _kategoris = [
    'Semua', 'Authentic', 'Moodboster', 'Kopi Susu', 'Rokusi'
  ];

  @override
  Widget build(BuildContext context) {
    final menuAsync = ref.watch(allMenuItemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Menu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddEditDialog(context, null),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primaryContainer,
              foregroundColor: AppColors.primary,
            ),
          ),
          const Gap(8),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Cari menu...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const Gap(AppSpacing.sm),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _kategoris.length,
                    separatorBuilder: (_, __) => const Gap(8),
                    itemBuilder: (context, i) {
                      final k = _kategoris[i];
                      final isSelected = k == _selectedKategori;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedKategori = k),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryContainer
                                : AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryContainer
                                  : AppColors.outlineVariant,
                            ),
                          ),
                          child: Text(
                            k,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Menu Grid
          Expanded(
            child: menuAsync.when(
              data: (menus) {
                var filtered = menus.where((m) {
                  final matchKategori = _selectedKategori == 'Semua' ||
                      m.kategori == _selectedKategori;
                  final matchSearch = _searchQuery.isEmpty ||
                      m.namaMenu
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                  return matchKategori && matchSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.coffee_outlined,
                            size: 64, color: AppColors.outline),
                        const Gap(AppSpacing.md),
                        Text(
                          'Tidak ada menu',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const Gap(AppSpacing.sm),
                        ElevatedButton.icon(
                          onPressed: () =>
                              _showAddEditDialog(context, null),
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Menu'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Gap(AppSpacing.sm),
                  itemBuilder: (context, i) =>
                      _MenuCard(
                    menu: filtered[i],
                    onEdit: () =>
                        _showAddEditDialog(context, filtered[i]),
                    onDelete: () =>
                        _showDeleteDialog(context, filtered[i]),
                    onToggle: (v) => ref
                        .read(menuServiceProvider)
                        .toggleAvailability(filtered[i].id, v),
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

  void _showAddEditDialog(BuildContext context, MenuItem? item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MenuFormSheet(menu: item),
    );
  }

  void _showDeleteDialog(BuildContext context, MenuItem item) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hapus Menu?'),
        content: Text('Hapus "${item.namaMenu}" dari daftar menu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(menuServiceProvider).deleteMenuItem(item);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${item.namaMenu} berhasil dihapus'),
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
}

class _MenuCard extends StatelessWidget {
  final MenuItem menu;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Function(bool) onToggle;

  const _MenuCard({
    required this.menu,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: menu.isAvailable
              ? AppColors.primaryContainer.withValues(alpha: 0.3)
              : AppColors.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          // Menu Image
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(AppRadius.lg)),
            child: Stack(
              children: [
                menu.imageUrl != null
                    ? Image.network(
                        menu.imageUrl!,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
                if (menu.hasLabel)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, size: 9, color: AppColors.primary),
                          const Gap(2),
                          Text(
                            menu.label.toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Info
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    menu.namaMenu,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: menu.isAvailable
                              ? null
                              : AppColors.outline,
                        ),
                  ),
                  const Gap(2),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          menu.kategori,
                          style: const TextStyle(
                            color: AppColors.onPrimaryContainer,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Gap(6),
                  Text(
                    CurrencyFormatter.format(menu.harga),
                    style: TextStyle(
                      color: menu.isAvailable
                          ? AppColors.primary
                          : AppColors.outline,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const Gap(4),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: menu.isAvailable
                              ? AppColors.success
                              : AppColors.outline,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Gap(4),
                      Text(
                        menu.isAvailable ? 'Tersedia' : 'Tidak Tersedia',
                        style: TextStyle(
                          color: menu.isAvailable
                              ? AppColors.success
                              : AppColors.outline,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Actions
          Column(
            children: [
              Switch.adaptive(
                value: menu.isAvailable,
                onChanged: onToggle,
                activeThumbColor: AppColors.primary,
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: onEdit,
                    color: AppColors.onSurfaceVariant,
                    constraints: const BoxConstraints(
                        minWidth: 32, minHeight: 32),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    onPressed: onDelete,
                    color: AppColors.error,
                    constraints: const BoxConstraints(
                        minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ],
          ),
          const Gap(8),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 90,
      height: 90,
      color: AppColors.surfaceHigh,
      child: const Icon(Icons.coffee, color: AppColors.outline, size: 32),
    );
  }
}

class _MenuFormSheet extends ConsumerStatefulWidget {
  final MenuItem? menu;
  const _MenuFormSheet({this.menu});

  @override
  ConsumerState<_MenuFormSheet> createState() => _MenuFormSheetState();
}

class _MenuFormSheetState extends ConsumerState<_MenuFormSheet> {
  final _namaController = TextEditingController();
  final _hargaController = TextEditingController();
  final _deskripsiController = TextEditingController();
  String _kategori = 'Authentic';
  String _label = '';
  XFile? _imageFile;
  bool _isLoading = false;

  final List<String> _kategoris = [
    'Authentic', 'Moodboster', 'Kopi Susu', 'Rokusi'
  ];
  final List<String> _labels = ['', 'Best Seller', 'Rekomendasi', 'Baru'];

  @override
  void initState() {
    super.initState();
    if (widget.menu != null) {
      _namaController.text = widget.menu!.namaMenu;
      _hargaController.text = widget.menu!.harga.toStringAsFixed(0);
      _deskripsiController.text = widget.menu!.deskripsi ?? '';
      _kategori = widget.menu!.kategori;
      _label = widget.menu!.label;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.menu == null ? 'Tambah Menu' : 'Edit Menu',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Gap(AppSpacing.lg),

              // Gambar
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLow,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(
                        color: AppColors.outlineVariant,
                        style: BorderStyle.solid),
                  ),
                  child: _imageFile != null
                      ? ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppRadius.lg),
                          child: kIsWeb
                              ? Image.network(
                                  _imageFile!.path,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  File(_imageFile!.path),
                                  fit: BoxFit.cover,
                                ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_photo_alternate_outlined,
                                size: 32, color: AppColors.outline),
                            const Gap(8),
                            Text(
                              'Tambah foto menu',
                              style: TextStyle(color: AppColors.outline),
                            ),
                          ],
                        ),
                ),
              ),
              const Gap(AppSpacing.md),

              TextField(
                controller: _namaController,
                decoration:
                    const InputDecoration(labelText: 'Nama Menu *'),
              ),
              const Gap(AppSpacing.sm),

              TextField(
                controller: _hargaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga *',
                  prefixText: 'Rp ',
                ),
              ),
              const Gap(AppSpacing.sm),

              TextField(
                controller: _deskripsiController,
                maxLines: 2,
                decoration:
                    const InputDecoration(labelText: 'Deskripsi (opsional)'),
              ),
              const Gap(AppSpacing.md),

              // Kategori
              Text('Kategori', style: Theme.of(context).textTheme.bodyMedium),
              const Gap(8),
              Wrap(
                spacing: 8,
                children: _kategoris
                    .map((k) => ChoiceChip(
                          label: Text(k),
                          selected: _kategori == k,
                          onSelected: (_) => setState(() => _kategori = k),
                          selectedColor: AppColors.primaryContainer,
                          labelStyle: TextStyle(
                            color: _kategori == k
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                            fontWeight: _kategori == k
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ))
                    .toList(),
              ),
              const Gap(AppSpacing.md),

              // Label
              Text('Label Promosi',
                  style: Theme.of(context).textTheme.bodyMedium),
              const Gap(8),
              Wrap(
                spacing: 8,
                children: _labels
                    .map((l) => ChoiceChip(
                          label: Text(l.isEmpty ? 'Tidak ada' : l),
                          selected: _label == l,
                          onSelected: (_) => setState(() => _label = l),
                          selectedColor: AppColors.primaryContainer,
                          labelStyle: TextStyle(
                            color: _label == l
                                ? AppColors.primary
                                : AppColors.onSurfaceVariant,
                          ),
                        ))
                    .toList(),
              ),
              const Gap(AppSpacing.xl),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : Text(widget.menu == null ? 'Simpan Menu' : 'Update Menu'),
                ),
              ),
              const Gap(AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) setState(() => _imageFile = file);
  }

  Future<void> _save() async {
    if (_namaController.text.isEmpty || _hargaController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan harga wajib diisi')),
      );
      return;
    }

    final harga = double.tryParse(
            _hargaController.text.replaceAll('.', '').replaceAll(',', '')) ??
        0;

    if (harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan harga yang valid')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final service = ref.read(menuServiceProvider);

      if (widget.menu == null) {
        await service.addMenuItem(
          MenuItem(
            id: '',
            namaMenu: _namaController.text,
            kategori: _kategori,
            harga: harga,
            label: _label,
            deskripsi: _deskripsiController.text.isNotEmpty
                ? _deskripsiController.text
                : null,
            createdAt: DateTime.now(),
          ),
          imageFile: _imageFile,
        );
      } else {
        await service.updateMenuItem(
          widget.menu!.copyWith(
            namaMenu: _namaController.text,
            kategori: _kategori,
            harga: harga,
            label: _label,
            deskripsi: _deskripsiController.text.isNotEmpty
                ? _deskripsiController.text
                : null,
          ),
          newImageFile: _imageFile,
        );
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.menu == null ? 'Menu berhasil ditambahkan' : 'Menu berhasil diperbarui',
            ),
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
