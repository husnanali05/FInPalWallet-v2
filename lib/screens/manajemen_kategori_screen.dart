import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/theme.dart';
import '../widgets/common_widgets.dart';
// ==========================================
// KATEGORI TRANSLATION SYSTEM
// ==========================================

class _KategoriTranslation {
  final String lang;
  _KategoriTranslation(this.lang);

  String get(String key, {Map<String, String>? args}) {
    final map = _strings[lang] ?? _strings['id']!;
    String val = map[key] ?? key;
    if (args != null) {
      args.forEach((k, v) {
        val = val.replaceAll('{$k}', v);
      });
    }
    return val;
  }

  static const _strings = {
    'id': {
      'title': 'Manajemen Kategori',
      'kategori': 'kategori',
      'sub': 'sub',
      'cari_kategori': 'Cari kategori...',
      'pengeluaran': 'Pengeluaran',
      'pemasukan': 'Pemasukan',
      'pemasukan_pengeluaran': 'Pemasukan/Pengeluaran',
      'edit_nama': 'Edit Nama',
      'jadikan_sub_kategori': 'Jadikan Sub-Kategori',
      'hapus': 'Hapus',
      'ganti_induk': 'Ganti Induk',
      'jadikan_kategori_utama': 'Jadikan Kategori Utama',
      'batal': 'Batal',
      'simpan': 'Simpan',
      'tambah_kategori': 'Tambah Kategori',
      'edit_kategori': 'Edit Kategori',
      'nama_kategori': 'Nama Kategori',
      'tipe_kategori': 'Tipe Kategori',
      'keduanya': 'Keduanya',
      'ikon_kustom': 'Ikon Kustom',
      'ikon_kustom_dipilih': 'Ikon Kustom Dipilih',
      'unggah_ikon_kustom': 'Unggah Ikon Kustom',
      'pilih_ikon': 'Pilih Ikon:',
      'tambah_sub_kategori': 'Tambah Sub-kategori',
      'info_banner_sub': 'Tipe sub-kategori akan mengikuti tipe kategori induk',
      'hapus_kategori_title': 'Hapus Kategori?',
      'hapus_kategori_desc': 'Apakah Anda yakin ingin menghapus kategori "{name}"? Transaksi yang sudah tercatat dengan kategori ini tidak akan terhapus.',
      'hapus_sub_kategori_title': 'Hapus Sub-kategori?',
      'hapus_sub_kategori_desc': 'Apakah Anda yakin ingin menghapus sub-kategori "{name}"? Transaksi yang sudah tercatat dengan sub-kategori ini tidak akan terhapus.',
      'pilih_kategori_induk': 'Pilih Kategori Induk',
      'pilih_kategori_induk_baru': 'Pilih Kategori Induk Baru',
      'tidak_ada_induk': 'Tidak ada kategori lain untuk dijadikan induk.',
      'snackbar_convert_sub': '"{name}" telah dijadikan sub-kategori dari "{parent}"',
      'snackbar_move_sub': 'Sub-kategori "{name}" dipindahkan ke "{parent}"',
      'snackbar_promote_main': '"{name}" berhasil dijadikan Kategori Utama',
      'error_empty_cat': 'Nama kategori tidak boleh kosong',
      'error_empty_sub': 'Nama subkategori tidak boleh kosong',
    },
    'en': {
      'title': 'Category Management',
      'kategori': 'categories',
      'sub': 'sub',
      'cari_kategori': 'Search categories...',
      'pengeluaran': 'Expenses',
      'pemasukan': 'Income',
      'pemasukan_pengeluaran': 'Income/Expenses',
      'edit_nama': 'Edit Name',
      'jadikan_sub_kategori': 'Make Sub-Category',
      'hapus': 'Delete',
      'ganti_induk': 'Change Parent',
      'jadikan_kategori_utama': 'Make Main Category',
      'batal': 'Cancel',
      'simpan': 'Save',
      'tambah_kategori': 'Add Category',
      'edit_kategori': 'Edit Category',
      'nama_kategori': 'Category Name',
      'tipe_kategori': 'Category Type',
      'keduanya': 'Both',
      'ikon_kustom': 'Custom Icon',
      'ikon_kustom_dipilih': 'Custom Icon Selected',
      'unggah_ikon_kustom': 'Upload Custom Icon',
      'pilih_ikon': 'Select Icon:',
      'tambah_sub_kategori': 'Add Sub-category',
      'info_banner_sub': 'Sub-category type will follow the parent category type',
      'hapus_kategori_title': 'Delete Category?',
      'hapus_kategori_desc': 'Are you sure you want to delete category "{name}"? Recorded transactions with this category won\'t be deleted.',
      'hapus_sub_kategori_title': 'Delete Sub-category?',
      'hapus_sub_kategori_desc': 'Are you sure you want to delete sub-category "{name}"? Recorded transactions with this sub-category won\'t be deleted.',
      'pilih_kategori_induk': 'Select Parent Category',
      'pilih_kategori_induk_baru': 'Select New Parent Category',
      'tidak_ada_induk': 'No other categories to use as parent.',
      'snackbar_convert_sub': '"{name}" has been made a sub-category of "{parent}"',
      'snackbar_move_sub': 'Sub-category "{name}" moved to "{parent}"',
      'snackbar_promote_main': '"{name}" successfully made a Main Category',
      'error_empty_cat': 'Category name cannot be empty',
      'error_empty_sub': 'Subcategory name cannot be empty',
    }
  };
}

class ManajemenKategoriScreen extends StatefulWidget {
  final List<Map<String, dynamic>> categories;
  final bool isDark;
  final String appLanguage;
  final Function(List<Map<String, dynamic>>) onChanged;

  const ManajemenKategoriScreen({
    super.key,
    required this.categories,
    required this.isDark,
    required this.appLanguage,
    required this.onChanged,
  });

  @override
  State<ManajemenKategoriScreen> createState() => _ManajemenKategoriScreenState();
}

class _ManajemenKategoriScreenState extends State<ManajemenKategoriScreen> {
  late List<Map<String, dynamic>> _localCats;
  bool _isSearchActive = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final Set<String> _expandedCategoryKeys = {};

  @override
  void initState() {
    super.initState();
    _localCats = List<Map<String, dynamic>>.from(widget.categories);
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _triggerUpdate() {
    widget.onChanged(_localCats);
  }

  int get _totalSubcategories {
    int total = 0;
    for (final c in _localCats) {
      if (c['subcategories'] != null) {
        total += (c['subcategories'] as List).length;
      }
    }
    return total;
  }

  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);

  void _showAddSubcategoryDialog(Map<String, dynamic> cat) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahSubKategoriDialog(
        parentCategory: cat,
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );

    if (result != null) {
      setState(() {
        final List<dynamic> subs = List<dynamic>.from(cat['subcategories'] ?? []);
        subs.add(result);
        cat['subcategories'] = subs;
      });
      _triggerUpdate();
    }
  }

  void _showDeleteConfirmDialog(Map<String, dynamic> cat) {
    final colors = NectarTheme(widget.isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t.get('hapus_kategori_title'), style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),
        content: Text(
          _t.get('hapus_kategori_desc', args: {'name': cat['name'] ?? ''}),
          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.red, elevation: 0),
            onPressed: () {
              setState(() {
                _localCats.removeWhere((c) => c['key'] == cat['key']);
              });
              _triggerUpdate();
              Navigator.pop(ctx);
            },
            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showConvertToSubcategoryDialog(Map<String, dynamic> cat) async {
    final targets = _localCats.where((c) => c['key'] != cat['key']).toList();
    final parent = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        final dialogColors = NectarTheme(widget.isDark);
        return AlertDialog(
          backgroundColor: dialogColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t.get('pilih_kategori_induk'), style: GoogleFonts.outfit(color: dialogColors.text, fontWeight: FontWeight.bold, fontSize: 16)),
          content: targets.isEmpty
              ? Text(_t.get('tidak_ada_induk'), style: GoogleFonts.outfit(color: dialogColors.textSub, fontSize: 13))
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: targets.length,
                    itemBuilder: (context, index) {
                      final target = targets[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        leading: CategoryIconWidget(
                          categoryName: target['key'] ?? target['name'],
                          size: 24,
                        ),
                        title: Text(
                          target['name'] as String,
                          style: GoogleFonts.outfit(color: dialogColors.text, fontSize: 14),
                        ),
                        onTap: () {
                          Navigator.pop(ctx, target);
                        },
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: dialogColors.textMuted)),
            ),
          ],
        );
      },
    );

    if (parent != null) {
      setState(() {
        final newSub = {
          'name': cat['name'],
          'iconCodePoint': cat['iconCodePoint'],
          'iconFontFamily': cat['iconFontFamily'],
          'customIconBase64': cat['customIconBase64'],
          'emoji': cat['emoji'],
        };
        final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);
        subs.add(newSub);
        parent['subcategories'] = subs;

        _localCats.removeWhere((c) => c['key'] == cat['key']);
      });
      _triggerUpdate();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t.get('snackbar_convert_sub', args: {'name': cat['name'], 'parent': parent['name']})),
        ),
      );
    }
  }

  void _showEditSubcategoryDialog(Map<String, dynamic> cat, Map<String, dynamic> sub) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahSubKategoriDialog(
        parentCategory: cat,
        subCategoryToEdit: sub,
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );

    if (result != null) {
      setState(() {
        final List<dynamic> subs = List<dynamic>.from(cat['subcategories'] ?? []);
        final idx = subs.indexWhere((s) => s['name'] == sub['name']);
        if (idx != -1) {
          subs[idx] = result;
        }
        cat['subcategories'] = subs;
      });
      _triggerUpdate();
    }
  }

  void _showChangeParentDialog(Map<String, dynamic> currentParent, Map<String, dynamic> sub) async {
    final targets = _localCats.where((c) => c['key'] != currentParent['key']).toList();
    final newParent = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) {
        final dialogColors = NectarTheme(widget.isDark);
        return AlertDialog(
          backgroundColor: dialogColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t.get('pilih_kategori_induk_baru'), style: GoogleFonts.outfit(color: dialogColors.text, fontWeight: FontWeight.bold, fontSize: 16)),
          content: targets.isEmpty
              ? Text(_t.get('tidak_ada_induk'), style: GoogleFonts.outfit(color: dialogColors.textSub, fontSize: 13))
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: targets.length,
                    itemBuilder: (context, index) {
                      final target = targets[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                        leading: CategoryIconWidget(
                          categoryName: target['key'] ?? target['name'],
                          size: 24,
                        ),
                        title: Text(
                          target['name'] as String,
                          style: GoogleFonts.outfit(color: dialogColors.text, fontSize: 14),
                        ),
                        onTap: () {
                          Navigator.pop(ctx, target);
                        },
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: dialogColors.textMuted)),
            ),
          ],
        );
      },
    );

    if (newParent != null) {
      setState(() {
        final List<dynamic> newSubs = List<dynamic>.from(newParent['subcategories'] ?? []);
        newSubs.add(sub);
        newParent['subcategories'] = newSubs;

        final List<dynamic> oldSubs = List<dynamic>.from(currentParent['subcategories'] ?? []);
        oldSubs.removeWhere((s) => s['name'] == sub['name']);
        currentParent['subcategories'] = oldSubs;
      });
      _triggerUpdate();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t.get('snackbar_move_sub', args: {'name': sub['name'], 'parent': newParent['name']})),
        ),
      );
    }
  }

  void _promoteToMainCategory(Map<String, dynamic> parent, Map<String, dynamic> sub) {
    setState(() {
      final newMain = {
        'key': 'cat-${DateTime.now().millisecondsSinceEpoch}',
        'name': sub['name'],
        'type': parent['type'] ?? 'expense',
        'iconCodePoint': sub['iconCodePoint'],
        'iconFontFamily': sub['iconFontFamily'],
        'customIconBase64': sub['customIconBase64'],
        'emoji': sub['emoji'],
        'subcategories': <dynamic>[],
      };
      _localCats.add(newMain);

      final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);
      subs.removeWhere((s) => s['name'] == sub['name']);
      parent['subcategories'] = subs;
    });
    _triggerUpdate();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_t.get('snackbar_promote_main', args: {'name': sub['name']})),
      ),
    );
  }

  void _showDeleteSubcategoryConfirmDialog(Map<String, dynamic> parent, Map<String, dynamic> sub) {
    final colors = NectarTheme(widget.isDark);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t.get('hapus_sub_kategori_title'), style: GoogleFonts.outfit(color: colors.text, fontWeight: FontWeight.bold)),
        content: Text(
          _t.get('hapus_sub_kategori_desc', args: {'name': sub['name'] ?? ''}),
          style: GoogleFonts.outfit(color: colors.textSub, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_t.get('batal'), style: GoogleFonts.outfit(color: colors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.red, elevation: 0),
            onPressed: () {
              setState(() {
                final List<dynamic> subs = List<dynamic>.from(parent['subcategories'] ?? []);
                subs.removeWhere((s) => s['name'] == sub['name']);
                parent['subcategories'] = subs;
              });
              _triggerUpdate();
              Navigator.pop(ctx);
            },
            child: Text(_t.get('hapus'), style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAddEditCategoryDialog(Map<String, dynamic>? catToEdit) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => TambahKategoriDialog(
        categoryToEdit: catToEdit,
        isDark: widget.isDark,
        appLanguage: widget.appLanguage,
      ),
    );

    if (result != null) {
      setState(() {
        if (catToEdit != null) {
          final idx = _localCats.indexWhere((c) => c['key'] == catToEdit['key']);
          if (idx != -1) {
            _localCats[idx] = result;
          }
        } else {
          _localCats.add(result);
        }
      });
      _triggerUpdate();
    }
  }

  Color _getCategoryColor(String type) {
    switch (type) {
      case 'income':
        return const Color(0xFF00D68F);
      case 'both':
        return const Color(0xFF1A73E8);
      case 'expense':
      default:
        return const Color(0xFFFF4757);
    }
  }

  IconData _getCategoryIconData(Map<String, dynamic> cat) {
    if (cat['iconCodePoint'] != null) {
      return IconData(
        cat['iconCodePoint'] as int,
        fontFamily: (cat['iconFontFamily'] as String?) ?? 'MaterialIcons',
      );
    }
    return Icons.credit_card_rounded;
  }

  Widget _buildSectionHeader(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label.toUpperCase(),
            style: GoogleFonts.outfit(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              color: color.withOpacity(0.15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(NectarTheme colors, Map<String, dynamic> cat) {
    final type = (cat['type'] as String?) ?? 'expense';
    final name = (cat['name'] as String?) ?? '';
    final color = _getCategoryColor(type);
    final iconData = _getCategoryIconData(cat);
    final customIconBase64 = cat['customIconBase64'] as String?;
    final key = cat['key'] as String;

    final subCategories = List<Map<String, dynamic>>.from(
        (cat['subcategories'] as List<dynamic>?)?.map((s) => Map<String, dynamic>.from(s)) ?? []);
    final isExpanded = _expandedCategoryKeys.contains(key);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Parent Card Container
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              // Tinted squircle icon box
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: customIconBase64 != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.memory(
                            base64Decode(customIconBase64),
                            width: 24,
                            height: 24,
                            fit: BoxFit.cover,
                          ),
                        )
                      : cat['iconCodePoint'] != null
                          ? Icon(iconData, color: color, size: 24)
                          : Text(
                              (cat['emoji'] as String?) ?? '📁',
                              style: const TextStyle(fontSize: 20),
                            ),
                ),
              ),
              const SizedBox(width: 14),
              // Name and subcategory list preview
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.outfit(
                        color: colors.text,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (subCategories.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subCategories.map((s) => s['name']).join(', '),
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Trailing elements
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Expand/collapse arrow if has subcategories
                  if (subCategories.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          if (isExpanded) {
                            _expandedCategoryKeys.remove(key);
                          } else {
                            _expandedCategoryKeys.add(key);
                          }
                        });
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        child: Icon(
                          isExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: colors.textMuted,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  // Blueish circle plus button
                  GestureDetector(
                    onTap: () => _showAddSubcategoryDialog(cat),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.accent.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add_rounded, color: colors.accent, size: 18),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Menu three dots (Popup menu button)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, color: colors.textMuted),
                    color: colors.card,
                    surfaceTintColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddEditCategoryDialog(cat);
                      } else if (val == 'convert_to_sub') {
                        _showConvertToSubcategoryDialog(cat);
                      } else if (val == 'delete') {
                        _showDeleteConfirmDialog(cat);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_square, color: colors.text, size: 16),
                            const SizedBox(width: 8),
                            Text(_t.get('edit_nama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'convert_to_sub',
                        child: Row(
                          children: [
                            Icon(Icons.subdirectory_arrow_right_rounded, color: colors.accent, size: 16),
                            const SizedBox(width: 8),
                            Text(_t.get('jadikan_sub_kategori'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_rounded, color: colors.red, size: 16),
                            const SizedBox(width: 8),
                            Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),

        // Expanded subcategories list
        if (isExpanded && subCategories.isNotEmpty)
          ...subCategories.map((sub) => _buildSubcategoryCard(colors, cat, sub, color)),
      ],
    );
  }

  Widget _buildSubcategoryCard(
      NectarTheme colors, Map<String, dynamic> parentCat, Map<String, dynamic> sub, Color parentColor) {
    final subName = (sub['name'] as String?) ?? '';
    final subCustomIconBase64 = sub['customIconBase64'] as String?;
    final subIconCodePoint = sub['iconCodePoint'] as int?;

    IconData subIconData = Icons.credit_card_rounded;
    if (subIconCodePoint != null) {
      subIconData = IconData(
        subIconCodePoint,
        fontFamily: (sub['iconFontFamily'] as String?) ?? 'MaterialIcons',
      );
    }

    return Container(
      margin: const EdgeInsets.only(left: 32, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.card.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          // Subcategory icon box
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: parentColor.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: subCustomIconBase64 != null && subCustomIconBase64.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        base64Decode(subCustomIconBase64),
                        width: 20,
                        height: 20,
                        fit: BoxFit.cover,
                      ),
                    )
                  : subIconCodePoint != null
                      ? Icon(subIconData, color: parentColor, size: 18)
                      : Text(
                          (sub['emoji'] as String?) ?? '📁',
                          style: const TextStyle(fontSize: 16),
                        ),
            ),
          ),
          const SizedBox(width: 12),
          // Subcategory Name
          Expanded(
            child: Text(
              subName,
              style: GoogleFonts.outfit(
                color: colors.textSub,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
          // Subcategory actions
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: colors.textMuted, size: 20),
            color: colors.card,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (val) {
              if (val == 'edit') {
                _showEditSubcategoryDialog(parentCat, sub);
              } else if (val == 'change_parent') {
                _showChangeParentDialog(parentCat, sub);
              } else if (val == 'make_main') {
                _promoteToMainCategory(parentCat, sub);
              } else if (val == 'delete') {
                _showDeleteSubcategoryConfirmDialog(parentCat, sub);
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_square, color: colors.text, size: 16),
                    const SizedBox(width: 8),
                    Text(_t.get('edit_nama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'change_parent',
                child: Row(
                  children: [
                    Icon(Icons.subdirectory_arrow_right_rounded, color: colors.accent, size: 16),
                    const SizedBox(width: 8),
                    Text(_t.get('ganti_induk'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'make_main',
                child: Row(
                  children: [
                    const Icon(Icons.alt_route_rounded, color: Color(0xFFFFB300), size: 16),
                    const SizedBox(width: 8),
                    Text(_t.get('jadikan_kategori_utama'), style: GoogleFonts.outfit(color: colors.text, fontSize: 13)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_rounded, color: colors.red, size: 16),
                    const SizedBox(width: 8),
                    Text(_t.get('hapus'), style: GoogleFonts.outfit(color: colors.red, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    // Filter categories by search query
    final filteredCats = _localCats.where((c) {
      final name = (c['name'] as String?) ?? '';
      return name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    // Grouping
    final expenseCats = filteredCats.where((c) => c['type'] == 'expense' || c['type'] == null).toList();
    final incomeCats = filteredCats.where((c) => c['type'] == 'income').toList();
    final bothCats = filteredCats.where((c) => c['type'] == 'both').toList();

    final mainWidget = Scaffold(
      backgroundColor: colors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SafeArea(
            child: Row(
              children: [
                // Back Button (Rounded Box)
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(Icons.chevron_left_rounded, color: colors.text),
                  ),
                ),
                const SizedBox(width: 14),
                // Title and subtitle
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t.get('title'),
                        style: GoogleFonts.outfit(
                          color: colors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${_localCats.length} ${_t.get('kategori')} • $_totalSubcategories ${_t.get('sub')}',
                        style: GoogleFonts.outfit(
                          color: colors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                // Search Button (Rounded Box)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isSearchActive = !_isSearchActive;
                      if (!_isSearchActive) _searchController.clear();
                    });
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.border),
                    ),
                    child: Icon(
                      _isSearchActive ? Icons.close_rounded : Icons.search_rounded,
                      color: colors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Plus Button (Rounded blue box with shadow)
                GestureDetector(
                  onTap: () => _showAddEditCategoryDialog(null),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: colors.accent.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Search Field if Active
          if (_isSearchActive)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: GoogleFonts.outfit(color: colors.text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: _t.get('cari_kategori'),
                  hintStyle: GoogleFonts.outfit(color: colors.textMuted, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: colors.textMuted, size: 18),
                  filled: true,
                  fillColor: colors.card,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.accent),
                  ),
                ),
              ),
            ),
          // Sections
          if (expenseCats.isNotEmpty) ...[
            _buildSectionHeader(_t.get('pengeluaran'), const Color(0xFFFF4757)),
            ...expenseCats.map((c) => _buildCategoryCard(colors, c)),
          ],
          if (incomeCats.isNotEmpty) ...[
            _buildSectionHeader(_t.get('pemasukan'), const Color(0xFF00D68F)),
            ...incomeCats.map((c) => _buildCategoryCard(colors, c)),
          ],
          if (bothCats.isNotEmpty) ...[
            _buildSectionHeader(_t.get('pemasukan_pengeluaran'), const Color(0xFF1A73E8)),
            ...bothCats.map((c) => _buildCategoryCard(colors, c)),
          ],
        ],
      ),
    );

    return Container(
      color: colors.bg,
      child: Center(
        child: ClipRect(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: mainWidget,
          ),
        ),
      ),
    );
  }
}

// ==========================================
// TAMBAH KATEGORI DIALOG
// ==========================================

class TambahKategoriDialog extends StatefulWidget {
  final Map<String, dynamic>? categoryToEdit;
  final bool isDark;
  final String appLanguage;

  const TambahKategoriDialog({
    super.key,
    this.categoryToEdit,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<TambahKategoriDialog> createState() => _TambahKategoriDialogState();
}

class _TambahKategoriDialogState extends State<TambahKategoriDialog> {
  final TextEditingController _nameController = TextEditingController();
  String selectedType = 'expense';
  String? customIconBase64;
  IconData? selectedIcon;
  String? selectedEmoji;
  String activeTab = 'icons';

  final List<IconData> iconList = [
    Icons.restaurant_rounded,
    Icons.directions_car_rounded,
    Icons.shopping_cart_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
    Icons.sports_esports_rounded,
    Icons.favorite_rounded,
    Icons.savings_rounded,
    Icons.home_rounded,
    Icons.trending_up_rounded,
    Icons.checkroom_rounded,
    Icons.computer_rounded,
    Icons.credit_card_rounded,
    Icons.monetization_on_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.swap_horiz_rounded,
    Icons.settings_rounded,
    Icons.assignment_rounded,
  ];

  final List<String> emojiList = [
    '🍜', '🚗', '🛒', '🛍️', '🧾', '🎮', '🏥', '🐖', '🏠', '📈', '👗', '💻', '💳', '💰', '👛', '✈️', '☕', '🎬'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.categoryToEdit != null) {
      final cat = widget.categoryToEdit!;
      _nameController.text = (cat['name'] as String?) ?? '';
      selectedType = (cat['type'] as String?) ?? 'expense';
      customIconBase64 = cat['customIconBase64'] as String?;
      if (cat['iconCodePoint'] != null) {
        selectedIcon = IconData(
          cat['iconCodePoint'] as int,
          fontFamily: (cat['iconFontFamily'] as String?) ?? 'MaterialIcons',
        );
      }
      selectedEmoji = cat['emoji'] as String?;
      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {
        activeTab = 'emoji';
      }
    } else {
      selectedIcon = Icons.restaurant_rounded;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t.get('error_empty_cat'))),
      );
      return;
    }

    String emoji = selectedEmoji ?? '📁';
    if (selectedIcon != null) {
      if (selectedIcon == Icons.restaurant_rounded) {
        emoji = '🍜';
      } else if (selectedIcon == Icons.directions_car_rounded) {
        emoji = '🚗';
      } else if (selectedIcon == Icons.shopping_cart_rounded) {
        emoji = '🛒';
      } else if (selectedIcon == Icons.shopping_bag_rounded) {
        emoji = '🛍️';
      } else if (selectedIcon == Icons.receipt_long_rounded) {
        emoji = '🧾';
      } else if (selectedIcon == Icons.sports_esports_rounded) {
        emoji = '🎮';
      } else if (selectedIcon == Icons.favorite_rounded) {
        emoji = '🏥';
      } else if (selectedIcon == Icons.savings_rounded) {
        emoji = '🐖';
      } else if (selectedIcon == Icons.home_rounded) {
        emoji = '🏠';
      } else if (selectedIcon == Icons.trending_up_rounded) {
        emoji = '📈';
      } else if (selectedIcon == Icons.checkroom_rounded) {
        emoji = '👗';
      } else if (selectedIcon == Icons.computer_rounded) {
        emoji = '💻';
      } else if (selectedIcon == Icons.credit_card_rounded) {
        emoji = '💳';
      } else if (selectedIcon == Icons.monetization_on_rounded) {
        emoji = '💰';
      } else if (selectedIcon == Icons.account_balance_wallet_rounded) {
        emoji = '👛';
      } else if (selectedIcon == Icons.swap_horiz_rounded) {
        emoji = '🔄';
      } else if (selectedIcon == Icons.settings_rounded) {
        emoji = '⚙️';
      } else if (selectedIcon == Icons.assignment_rounded) {
        emoji = '📝';
      }
    }

    final key = widget.categoryToEdit != null
        ? widget.categoryToEdit!['key'] as String
        : 'cat-${DateTime.now().millisecondsSinceEpoch}';

    final result = {
      'key': key,
      'name': _nameController.text.trim(),
      'type': selectedType,
      'iconCodePoint': selectedIcon?.codePoint,
      'iconFontFamily': selectedIcon?.fontFamily,
      'customIconBase64': customIconBase64,
      'emoji': emoji,
      'subcategories': widget.categoryToEdit != null
          ? List<dynamic>.from(widget.categoryToEdit!['subcategories'] ?? [])
          : <dynamic>[],
    };

    Navigator.pop(context, result);
  }

  Widget _buildSegmentItem(NectarTheme colors, String key, String label, IconData icon) {
    final isSelected = selectedType == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedType = key),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.horizontal(
              left: key == 'expense' ? const Radius.circular(10) : Radius.zero,
              right: key == 'both' ? const Radius.circular(10) : Radius.zero,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSelected)
                const Icon(Icons.check_rounded, color: Colors.white, size: 14)
              else
                Icon(icon, color: colors.accent, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    color: isSelected ? Colors.white : colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(NectarTheme colors, String key, String label) {
    final isSelected = activeTab == key;
    return GestureDetector(
      onTap: () => setState(() => activeTab = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.accent : colors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : colors.textSub,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        width: 400,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gradient Header
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.accent, colors.accentLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.add, color: colors.accent, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      widget.categoryToEdit != null ? _t.get('edit_kategori') : _t.get('tambah_kategori'),
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              // Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nama Kategori
                      Row(
                        children: [
                          Icon(Icons.text_fields_rounded, color: colors.accent, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('nama_kategori'),
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.outfit(color: colors.text),
                        decoration: InputDecoration(
                          hintText: _t.get('nama_kategori'),
                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                          filled: true,
                          fillColor: colors.elevatedCard,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.accent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Tipe Kategori
                      Row(
                        children: [
                          Icon(Icons.local_offer_rounded, color: colors.accent, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('tipe_kategori'),
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.accent),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _buildSegmentItem(colors, 'expense', _t.get('pengeluaran'), Icons.arrow_upward_rounded),
                            _buildSegmentItem(colors, 'income', _t.get('pemasukan'), Icons.arrow_downward_rounded),
                            _buildSegmentItem(colors, 'both', _t.get('keduanya'), Icons.account_balance_wallet_rounded),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Ikon Kustom
                      Row(
                        children: [
                          const Icon(Icons.military_tech_rounded, color: Colors.amber, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('ikon_kustom'),
                            style: GoogleFonts.outfit(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final picker = ImagePicker();
                          final XFile? image = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1024,
                            maxHeight: 1024,
                            imageQuality: 80,
                          );
                          if (image != null) {
                            final bytes = await image.readAsBytes();
                            setState(() {
                              customIconBase64 = base64Encode(bytes);
                              selectedIcon = null;
                              selectedEmoji = null;
                            });
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.amber, width: 2),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.amber.withOpacity(0.04),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.military_tech_rounded, color: Colors.amber),
                              const SizedBox(width: 8),
                              Text(
                                customIconBase64 != null ? _t.get('ikon_kustom_dipilih') : _t.get('unggah_ikon_kustom'),
                                style: GoogleFonts.outfit(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Pilih Ikon
                      Row(
                        children: [
                          Icon(Icons.face_unlock_rounded, color: colors.accent, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('pilih_ikon'),
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTabItem(colors, 'icons', 'Icons'),
                          const SizedBox(width: 12),
                          _buildTabItem(colors, 'emoji', 'Emoji'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Grid List
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.elevatedCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border),
                        ),
                        height: 180,
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: activeTab == 'icons' ? iconList.length : emojiList.length,
                          itemBuilder: (ctx, idx) {
                            if (activeTab == 'icons') {
                              final icon = iconList[idx];
                              final isSelected = selectedIcon == icon && customIconBase64 == null;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIcon = icon;
                                    selectedEmoji = null;
                                    customIconBase64 = null;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected ? colors.accent : colors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: isSelected ? colors.accent : colors.textSub,
                                    size: 20,
                                  ),
                                ),
                              );
                            } else {
                              final emoji = emojiList[idx];
                              final isSelected = selectedEmoji == emoji && customIconBase64 == null;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedEmoji = emoji;
                                    selectedIcon = null;
                                    customIconBase64 = null;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected ? colors.accent : colors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom Buttons
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          _t.get('batal'),
                          style: GoogleFonts.outfit(
                            color: colors.textSub,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        onPressed: _save,
                        child: Text(
                          _t.get('simpan'),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// TAMBAH SUB-KATEGORI DIALOG
// ==========================================

class TambahSubKategoriDialog extends StatefulWidget {
  final Map<String, dynamic> parentCategory;
  final Map<String, dynamic>? subCategoryToEdit;
  final bool isDark;
  final String appLanguage;

  const TambahSubKategoriDialog({
    super.key,
    required this.parentCategory,
    this.subCategoryToEdit,
    required this.isDark,
    required this.appLanguage,
  });

  @override
  State<TambahSubKategoriDialog> createState() => _TambahSubKategoriDialogState();
}

class _TambahSubKategoriDialogState extends State<TambahSubKategoriDialog> {
  final TextEditingController _nameController = TextEditingController();
  String? customIconBase64;
  IconData? selectedIcon;
  String? selectedEmoji;
  String activeTab = 'icons';

  final List<IconData> iconList = [
    Icons.restaurant_rounded,
    Icons.directions_car_rounded,
    Icons.shopping_cart_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
    Icons.sports_esports_rounded,
    Icons.favorite_rounded,
    Icons.savings_rounded,
    Icons.home_rounded,
    Icons.trending_up_rounded,
    Icons.checkroom_rounded,
    Icons.computer_rounded,
    Icons.credit_card_rounded,
    Icons.monetization_on_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.swap_horiz_rounded,
    Icons.settings_rounded,
    Icons.assignment_rounded,
  ];

  final List<String> emojiList = [
    '🍜', '🚗', '🛒', '🛍️', '🧾', '🎮', '🏥', '🐖', '🏠', '📈', '👗', '💻', '💳', '💰', '👛', '✈️', '☕', '🎬'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.subCategoryToEdit != null) {
      final sub = widget.subCategoryToEdit!;
      _nameController.text = (sub['name'] as String?) ?? '';
      customIconBase64 = sub['customIconBase64'] as String?;
      if (sub['iconCodePoint'] != null) {
        selectedIcon = IconData(
          sub['iconCodePoint'] as int,
          fontFamily: (sub['iconFontFamily'] as String?) ?? 'MaterialIcons',
        );
      }
      selectedEmoji = sub['emoji'] as String?;
      if (selectedEmoji != null && selectedIcon == null && customIconBase64 == null) {
        activeTab = 'emoji';
      }
    } else {
      selectedIcon = Icons.restaurant_rounded;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  _KategoriTranslation get _t => _KategoriTranslation(widget.appLanguage);

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t.get('error_empty_sub'))),
      );
      return;
    }

    String emoji = selectedEmoji ?? '📁';
    if (selectedIcon != null) {
      if (selectedIcon == Icons.restaurant_rounded) {
        emoji = '🍜';
      } else if (selectedIcon == Icons.directions_car_rounded) {
        emoji = '🚗';
      } else if (selectedIcon == Icons.shopping_cart_rounded) {
        emoji = '🛒';
      } else if (selectedIcon == Icons.shopping_bag_rounded) {
        emoji = '🛍️';
      } else if (selectedIcon == Icons.receipt_long_rounded) {
        emoji = '🧾';
      } else if (selectedIcon == Icons.sports_esports_rounded) {
        emoji = '🎮';
      } else if (selectedIcon == Icons.favorite_rounded) {
        emoji = '🏥';
      } else if (selectedIcon == Icons.savings_rounded) {
        emoji = '🐖';
      } else if (selectedIcon == Icons.home_rounded) {
        emoji = '🏠';
      } else if (selectedIcon == Icons.trending_up_rounded) {
        emoji = '📈';
      } else if (selectedIcon == Icons.checkroom_rounded) {
        emoji = '👗';
      } else if (selectedIcon == Icons.computer_rounded) {
        emoji = '💻';
      } else if (selectedIcon == Icons.credit_card_rounded) {
        emoji = '💳';
      } else if (selectedIcon == Icons.monetization_on_rounded) {
        emoji = '💰';
      } else if (selectedIcon == Icons.account_balance_wallet_rounded) {
        emoji = '👛';
      } else if (selectedIcon == Icons.swap_horiz_rounded) {
        emoji = '🔄';
      } else if (selectedIcon == Icons.settings_rounded) {
        emoji = '⚙️';
      } else if (selectedIcon == Icons.assignment_rounded) {
        emoji = '📝';
      }
    }

    final result = {
      'name': _nameController.text.trim(),
      'iconCodePoint': selectedIcon?.codePoint,
      'iconFontFamily': selectedIcon?.fontFamily,
      'customIconBase64': customIconBase64,
      'emoji': emoji,
    };

    Navigator.pop(context, result);
  }

  Widget _buildTabItem(NectarTheme colors, String key, String label) {
    final isSelected = activeTab == key;
    return GestureDetector(
      onTap: () => setState(() => activeTab = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.accent : colors.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            color: isSelected ? Colors.white : colors.textSub,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = NectarTheme(widget.isDark);
    final parentName = widget.parentCategory['name'] as String? ?? '';
    final parentEmoji = widget.parentCategory['emoji'] as String? ?? '📁';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(24),
        ),
        width: 400,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gradient Header
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.accent, colors.accentLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.merge_type_rounded, color: colors.accent, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t.get('tambah_sub_kategori'),
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$parentEmoji $parentName',
                            style: GoogleFonts.outfit(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              // Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nama Kategori Label
                      Row(
                        children: [
                          Icon(Icons.text_fields_rounded, color: colors.accent, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('nama_kategori'),
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _nameController,
                        style: GoogleFonts.outfit(color: colors.text),
                        decoration: InputDecoration(
                          hintText: _t.get('nama_kategori'),
                          hintStyle: GoogleFonts.outfit(color: colors.textMuted),
                          filled: true,
                          fillColor: colors.elevatedCard,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colors.accent),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Info Banner
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.accent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colors.accent.withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: colors.accent, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _t.get('info_banner_sub'),
                                style: GoogleFonts.outfit(
                                  color: colors.textSub,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Ikon Kustom
                      Row(
                        children: [
                          const Icon(Icons.military_tech_rounded, color: Colors.amber, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('ikon_kustom'),
                            style: GoogleFonts.outfit(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final picker = ImagePicker();
                          final XFile? image = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1024,
                            maxHeight: 1024,
                            imageQuality: 80,
                          );
                          if (image != null) {
                            final bytes = await image.readAsBytes();
                            setState(() {
                              customIconBase64 = base64Encode(bytes);
                              selectedIcon = null;
                              selectedEmoji = null;
                            });
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.amber, width: 2),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.amber.withOpacity(0.04),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.military_tech_rounded, color: Colors.amber),
                              const SizedBox(width: 8),
                              Text(
                                customIconBase64 != null ? _t.get('ikon_kustom_dipilih') : _t.get('unggah_ikon_kustom'),
                                style: GoogleFonts.outfit(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Pilih Ikon
                      Row(
                        children: [
                          Icon(Icons.face_unlock_rounded, color: colors.accent, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _t.get('pilih_ikon'),
                            style: GoogleFonts.outfit(
                              color: colors.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildTabItem(colors, 'icons', 'Icons'),
                          const SizedBox(width: 12),
                          _buildTabItem(colors, 'emoji', 'Emoji'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Grid List
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.elevatedCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border),
                        ),
                        height: 180,
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemCount: activeTab == 'icons' ? iconList.length : emojiList.length,
                          itemBuilder: (ctx, idx) {
                            if (activeTab == 'icons') {
                              final icon = iconList[idx];
                              final isSelected = selectedIcon == icon && customIconBase64 == null;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedIcon = icon;
                                    selectedEmoji = null;
                                    customIconBase64 = null;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected ? colors.accent : colors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Icon(
                                    icon,
                                    color: isSelected ? colors.accent : colors.textSub,
                                    size: 20,
                                  ),
                                ),
                              );
                            } else {
                              final emoji = emojiList[idx];
                              final isSelected = selectedEmoji == emoji && customIconBase64 == null;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedEmoji = emoji;
                                    selectedIcon = null;
                                    customIconBase64 = null;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected ? colors.accent.withOpacity(0.1) : colors.card,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected ? colors.accent : colors.border,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    emoji,
                                    style: const TextStyle(fontSize: 18),
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom Buttons
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          _t.get('batal'),
                          style: GoogleFonts.outfit(
                            color: colors.textSub,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                        ),
                        onPressed: _save,
                        child: Text(
                          _t.get('simpan'),
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
