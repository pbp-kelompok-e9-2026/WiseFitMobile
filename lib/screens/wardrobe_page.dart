import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class ClothingItemModel {
  final String id;
  final String name;
  final String category;
  final String material;
  final double price;
  final String purchaseDate;
  final String imageUrl;
  int wearCount;
  double costPerWear;

  ClothingItemModel({
    required this.id,
    required this.name,
    required this.category,
    required this.material,
    required this.price,
    required this.purchaseDate,
    this.imageUrl = '',
    this.wearCount = 0,
    double? costPerWear,
  }) : costPerWear = costPerWear ?? (wearCount == 0 ? price : price / wearCount);

  factory ClothingItemModel.fromJson(Map<String, dynamic> json) {
    final priceVal = double.tryParse(json['price']?.toString() ?? '0') ?? 0;
    final wearVal = int.tryParse(json['wear_count']?.toString() ?? '0') ?? 0;
    final cpwVal = double.tryParse(json['cost_per_wear']?.toString() ?? '');
    return ClothingItemModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Tanpa Nama').toString(),
      category: (json['category'] ?? 'TOP').toString().toUpperCase(),
      material: (json['material'] ?? 'Cotton').toString(),
      price: priceVal,
      purchaseDate: (json['purchase_date'] ?? '-').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      wearCount: wearVal,
      costPerWear: cpwVal,
    );
  }
}

class WardrobePage extends StatefulWidget {
  const WardrobePage({
    super.key,
    this.baseUrl,
    this.sessionToken,
  });

  final String? baseUrl;
  final String? sessionToken;

  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  static const Color bgCream = Color(0xFFF3EFE7);
  static const Color inkBlack = Color(0xFF1C1B17);
  static const Color mutedText = Color(0xFF78756E);
  static const Color lineBorder = Color(0xFFD8D2C5);

  static const List<Color> earthyCardColors = [
    Color(0xFFA3B19B),
    Color(0xFFE2BEB4),
    Color(0xFFD0C8B8),
    Color(0xFF888F70),
  ];

  final _categories = const [
    {'value': 'ALL', 'label': 'Semua'},
    {'value': 'TOP', 'label': 'Tops'},
    {'value': 'BOTTOM', 'label': 'Bottoms'},
    {'value': 'OUTER', 'label': 'Outer'},
    {'value': 'DRESS', 'label': 'Dress'},
    {'value': 'SHOES', 'label': 'Shoes'},
    {'value': 'ACCESSORY', 'label': 'Accessory'},
  ];

  String get _resolvedBaseUrl {
    if (widget.baseUrl != null && widget.baseUrl!.isNotEmpty) {
      return widget.baseUrl!.replaceAll(RegExp(r'/+$'), '');
    }
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured.replaceAll(RegExp(r'/+$'), '');
    return 'https://zidan-fauzan-wearwise.pws.cs.ui.ac.id';
  }

  CookieRequest? _tryReadCookieRequest() {
    try {
      return context.read<CookieRequest>();
    } catch (_) {
      return null;
    }
  }

  bool get _hasActiveSession {
    if (widget.sessionToken != null && widget.sessionToken!.isNotEmpty) {
      return true;
    }
    final cookieReq = _tryReadCookieRequest();
    return cookieReq != null && cookieReq.loggedIn;
  }

  Map<String, String> _authHeaders({bool jsonBody = false}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (jsonBody) headers['Content-Type'] = 'application/json';
    if (widget.sessionToken != null && widget.sessionToken!.isNotEmpty) {
      headers['Authorization'] = 'Token ${widget.sessionToken}';
    } else {
      final cookieReq = _tryReadCookieRequest();
      if (cookieReq != null) {
        headers.addAll(cookieReq.headers);
      }
    }
    return headers;
  }

  String _selectedCategory = 'ALL';
  String _searchQuery = '';
  bool _isSearching = false;
  bool _isLoading = false;
  final TextEditingController _searchController = TextEditingController();

  // Data awal fallback saat modul login bersama belum terhubung
  final List<ClothingItemModel> _items = [
    ClothingItemModel(
      id: 'local-1',
      name: 'Linen Overshirt',
      category: 'TOP',
      material: '100% Linen',
      price: 420000,
      purchaseDate: '2025-11-10',
      wearCount: 14,
    ),
    ClothingItemModel(
      id: 'local-2',
      name: 'Pleated Wide Trousers',
      category: 'BOTTOM',
      material: 'Organic Cotton',
      price: 550000,
      purchaseDate: '2025-10-02',
      wearCount: 11,
    ),
    ClothingItemModel(
      id: 'local-3',
      name: 'Structured Wool Blazer',
      category: 'OUTER',
      material: 'Recycled Wool',
      price: 890000,
      purchaseDate: '2025-09-15',
      wearCount: 8,
    ),
    ClothingItemModel(
      id: 'local-4',
      name: 'Minimalist Leather Loafers',
      category: 'SHOES',
      material: 'Vegetable-Tanned Leather',
      price: 780000,
      purchaseDate: '2025-08-20',
      wearCount: 19,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_hasActiveSession) {
        _fetchWardrobe();
      }
    });
  }

  Future<void> _fetchWardrobe() async {
    if (!_hasActiveSession) return;
    setState(() => _isLoading = true);

    try {
      final queryParam =
          _selectedCategory == 'ALL' ? '' : '?category=$_selectedCategory';
      final uri = Uri.parse('$_resolvedBaseUrl/api/wardrobe/$queryParam');
      final res = await http.get(uri, headers: _authHeaders());

      if (!mounted) return;
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is List) {
          setState(() {
            _items
              ..clear()
              ..addAll(
                decoded.map(
                  (e) => ClothingItemModel.fromJson(e as Map<String, dynamic>),
                ),
              );
          });
        }
      }
    } catch (_) {
      // Tetap gunakan state saat ini jika server belum dapat dijangkau
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _incrementWear(ClothingItemModel item) async {
    if (_hasActiveSession && !item.id.startsWith('local-')) {
      try {
        final uri = Uri.parse(
          '$_resolvedBaseUrl/api/wardrobe/${item.id}/increment-wear/',
        );
        final res = await http.post(uri, headers: _authHeaders(jsonBody: true));
        if (res.statusCode == 200 && mounted) {
          final updated = ClothingItemModel.fromJson(
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>,
          );
          setState(() {
            item.wearCount = updated.wearCount;
            item.costPerWear = updated.costPerWear;
          });
          _showWearSnackBar(item);
          return;
        }
      } catch (_) {}
    }

    setState(() {
      item.wearCount += 1;
      item.costPerWear = item.price / item.wearCount;
    });
    _showWearSnackBar(item);
  }

  void _showWearSnackBar(ClothingItemModel item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${item.name} dipakai (${item.wearCount}x) · CPW: ${_formatRupiah(item.costPerWear)}',
        ),
        backgroundColor: inkBlack,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteItem(ClothingItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgCream,
        title: const Text('Hapus pakaian?', style: TextStyle(color: inkBlack)),
        content: Text(
          'Hapus "${item.name}" dari koleksi wardrobe kamu?',
          style: const TextStyle(color: mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: inkBlack)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFA84343),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    if (_hasActiveSession && !item.id.startsWith('local-')) {
      try {
        final uri = Uri.parse('$_resolvedBaseUrl/api/wardrobe/${item.id}/');
        await http.delete(uri, headers: _authHeaders());
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _items.removeWhere((e) => e.id == item.id);
    });
  }

  List<ClothingItemModel> get _filteredItems {
    return _items.where((item) {
      final matchCat =
          _selectedCategory == 'ALL' || item.category == _selectedCategory;
      final matchQuery = _searchQuery.isEmpty ||
          item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.material.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchCat && matchQuery;
    }).toList();
  }

  String _formatRupiah(double value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  void _openAddClothingSheet() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final materialCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final imageUrlCtrl = TextEditingController();
    String selectedCat = 'TOP';
    bool isSaving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bgCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          20,
          24,
          MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) => Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: lineBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '04 — NEW PIECE',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1.5,
                      color: mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tambah ke Wardrobe',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 26,
                      color: inkBlack,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: _inputDecoration('Nama pakaian (cth: Linen Shirt)'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedCat,
                    dropdownColor: bgCream,
                    decoration: _inputDecoration('Kategori'),
                    items: _categories
                        .where((c) => c['value'] != 'ALL')
                        .map(
                          (c) => DropdownMenuItem(
                            value: c['value'],
                            child: Text(c['label']!),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedCat = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: materialCtrl,
                    decoration: _inputDecoration('Material (cth: Organic Cotton)'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Harga beli (Rp)'),
                    validator: (v) {
                      final val = double.tryParse(v?.trim() ?? '');
                      if (val == null || val <= 0) {
                        return 'Masukkan harga valid (> 0)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: imageUrlCtrl,
                    decoration: _inputDecoration('URL Foto (opsional)'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: inkBlack,
                      foregroundColor: bgCream,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setModalState(() => isSaving = true);

                            final payload = {
                              'name': nameCtrl.text.trim(),
                              'category': selectedCat,
                              'material': materialCtrl.text.trim(),
                              'price': double.parse(priceCtrl.text.trim()),
                              'purchase_date': DateTime.now()
                                  .toIso8601String()
                                  .split('T')[0],
                              'image_url': imageUrlCtrl.text.trim(),
                            };

                            if (_hasActiveSession) {
                              try {
                                final uri = Uri.parse(
                                  '$_resolvedBaseUrl/api/wardrobe/',
                                );
                                final res = await http.post(
                                  uri,
                                  headers: _authHeaders(jsonBody: true),
                                  body: jsonEncode(payload),
                                );
                                if (res.statusCode == 201 && sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                  _fetchWardrobe();
                                  return;
                                }
                              } catch (_) {}
                            }

                            if (!sheetCtx.mounted) return;
                            setState(() {
                              _items.insert(
                                0,
                                ClothingItemModel(
                                  id: 'local-${DateTime.now().millisecondsSinceEpoch}',
                                  name: payload['name'] as String,
                                  category: payload['category'] as String,
                                  material: payload['material'] as String,
                                  price: payload['price'] as double,
                                  purchaseDate:
                                      payload['purchase_date'] as String,
                                  imageUrl: payload['image_url'] as String,
                                ),
                              );
                            });
                            Navigator.pop(sheetCtx);
                          },
                    child: Text(
                      isSaving ? 'Menyimpan...' : 'Simpan Pakaian',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: mutedText, fontSize: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: lineBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: inkBlack, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFA84343)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFA84343)),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _filteredItems;

    return Scaffold(
      backgroundColor: bgCream,
      appBar: AppBar(
        backgroundColor: bgCream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: lineBorder, height: 1),
        ),
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: inkBlack, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'Cari nama atau bahan pakaian...',
                  hintStyle: TextStyle(color: mutedText),
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              )
            : const Text(
                'WARDROBE',
                style: TextStyle(
                  color: inkBlack,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.8,
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: inkBlack,
            ),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Color(0xFFE2BEB4),
              child: Text(
                'U',
                style: TextStyle(
                  color: inkBlack,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddClothingSheet,
        backgroundColor: inkBlack,
        foregroundColor: bgCream,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          'Tambah pakaian',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
      ),
      body: RefreshIndicator(
        color: inkBlack,
        onRefresh: _fetchWardrobe,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '04 — WARDROBE',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.6,
                        color: mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Your wardrobe is already a collection.',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 32,
                        height: 1.15,
                        color: inkBlack,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "See what you wear, what you don't, and what deserves another chance.",
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: mutedText,
                      ),
                    ),
                    if (!_hasActiveSession) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: lineBorder),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Mode pratinjau lokal · Sinkronisasi PWS aktif otomatis setelah login bersama terhubung.',
                          style: TextStyle(fontSize: 12, color: mutedText),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _categories.map((cat) {
                          final isSelected = _selectedCategory == cat['value'];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(cat['label']!),
                              selected: isSelected,
                              showCheckmark: false,
                              backgroundColor: bgCream,
                              selectedColor: inkBlack,
                              labelStyle: TextStyle(
                                color: isSelected ? bgCream : inkBlack,
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: isSelected ? inkBlack : lineBorder,
                                ),
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = cat['value']!;
                                });
                                if (_hasActiveSession) _fetchWardrobe();
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: inkBlack),
                ),
              )
            else if (visibleItems.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Belum ada pakaian di kategori ini.',
                    style: TextStyle(color: mutedText, fontSize: 14),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 24,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.56,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = visibleItems[index];
                      final placeholderColor =
                          earthyCardColors[index % earthyCardColors.length];
                      return _WardrobeGridCard(
                        item: item,
                        placeholderColor: placeholderColor,
                        cpwText: '${_formatRupiah(item.costPerWear)} / wear',
                        onIncrementWear: () => _incrementWear(item),
                        onDelete: () => _deleteItem(item),
                      );
                    },
                    childCount: visibleItems.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WardrobeGridCard extends StatelessWidget {
  const _WardrobeGridCard({
    required this.item,
    required this.placeholderColor,
    required this.cpwText,
    required this.onIncrementWear,
    required this.onDelete,
  });

  final ClothingItemModel item;
  final Color placeholderColor;
  final String cpwText;
  final VoidCallback onIncrementWear;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    const Color inkBlack = Color(0xFF1C1B17);
    const Color mutedText = Color(0xFF78756E);
    const Color terracotta = Color(0xFFC27A62);
    const Color lineBorder = Color(0xFFD8D2C5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: placeholderColor,
              border: Border.all(color: lineBorder, width: 1),
            ),
            child: item.imageUrl.isNotEmpty
                ? Image.network(
                    item.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 20,
            color: inkBlack,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${item.wearCount} wears · ${item.material}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: mutedText,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          cpwText,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: terracotta,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onIncrementWear,
                style: OutlinedButton.styleFrom(
                  foregroundColor: inkBlack,
                  side: const BorderSide(color: inkBlack, width: 0.8),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: const Size(0, 30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text('+ Pakai', style: TextStyle(fontSize: 11)),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: onDelete,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: lineBorder),
                ),
                child: const Icon(
                  Icons.delete_outline,
                  size: 15,
                  color: mutedText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}