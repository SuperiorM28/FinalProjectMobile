part of '../owner_home_screen.dart';

/// Widget formulir bottom sheet untuk mendaftarkan kos baru atau mengedit kos yang ada.
class _RegisterKosFormSheet extends StatefulWidget {
  const _RegisterKosFormSheet({
    this.initialProperty,
    required this.onSaved,
  });

  final KosPropertyItem? initialProperty;
  final ValueChanged<KosPropertyItem> onSaved;

  @override
  State<_RegisterKosFormSheet> createState() => _RegisterKosFormSheetState();
}

class _RegisterKosFormSheetState extends State<_RegisterKosFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late String _selectedType;
  String? _selectedPhoto;
  bool _isPickingPhoto = false;
  late List<_RoomTypeEntry> _roomTypes;

  bool get _isEditing => widget.initialProperty != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialProperty;
    _nameController = TextEditingController(
      text: initial?.name ?? '',
    );
    _addressController = TextEditingController(
      text: initial?.address ?? '',
    );

    if (initial != null) {
      if (initial.type.contains('Putri')) {
        _selectedType = 'Putri';
      } else if (initial.type.contains('Campur')) {
        _selectedType = 'Campur';
      } else {
        _selectedType = 'Putra';
      }
      _selectedPhoto =
          (initial.imageAsset?.startsWith('data:image/') ?? false)
              ? initial.imageAsset
              : null;
      if (initial.roomTypes.isNotEmpty) {
        _roomTypes = initial.roomTypes
            .map((r) => _RoomTypeEntry(
                  name: r.name,
                  count: r.count,
                  price: r.price,
                  roomNumbers: r.roomNumbers,
                ))
            .toList();
      } else {
        _roomTypes = [];
      }
    } else {
      _selectedType = 'Putra';
      _selectedPhoto = null;
      _roomTypes = [];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  int get _totalRooms => _roomTypes.fold<int>(0, (acc, item) => acc + item.count);

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing ? 'Edit Properti Kos' : 'Daftarkan Kos Baru',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditing
                                ? 'Perbarui detail properti, tipe kamar, dan jumlah kamar Anda.'
                                : 'Tambahkan cabang properti ke portofolio KosKu Anda.',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      color: const Color(0xFF64748B),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 12),

              // Formulir
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                  children: [
                    // Field 1: Nama Kos
                    const Row(
                      children: [
                        Icon(Icons.home_work_outlined, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Nama Kos / Properti *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9).withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Field 2: Tipe Kos (Putra / Putri / Campur)
                    const Row(
                      children: [
                        Icon(Icons.people_outline, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Tipe Kos *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: ['Putra', 'Putri', 'Campur'].map((t) {
                        final isSel = _selectedType == t;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: InkWell(
                              onTap: () => setState(() => _selectedType = t),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSel ? const Color(0xFF1D4ED8) : Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSel ? const Color(0xFF1D4ED8) : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      t == 'Putra'
                                          ? Icons.male
                                          : (t == 'Putri' ? Icons.female : Icons.group),
                                      size: 16,
                                      color: isSel ? Colors.white : const Color(0xFF475569),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      t,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSel ? Colors.white : const Color(0xFF475569),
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
                    const SizedBox(height: 14),

                    // Field 3: Lokasi / Alamat Lengkap
                    const Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 15, color: Color(0xFF1D4ED8)),
                        SizedBox(width: 6),
                        Text(
                          'Lokasi / Alamat Lengkap *',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9).withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        suffixIcon: const Icon(Icons.location_on, color: Color(0xFF2563EB), size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Field 4: Tipe Kamar & Harga Sewa
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.meeting_room_outlined, size: 15, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              'Tipe Kamar & Harga Sewa *',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Total: $_totalRooms Kamar',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Atur harga sewa berbeda untuk tiap tipe kamar di kos ini',
                      style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 8),

                    // List Tipe Kamar Cards
                    ..._roomTypes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final r = entry.value;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Nama / Tipe Kamar', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                                      const SizedBox(height: 3),
                                      TextFormField(
                                        initialValue: r.name,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        ),
                                        onChanged: (val) => r.name = val,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Jumlah', style: TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                                      const SizedBox(height: 3),
                                      TextFormField(
                                        initialValue: r.count.toString(),
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                        decoration: const InputDecoration(
                                          isDense: true,
                                          suffixText: 'Kmr',
                                          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                        ),
                                        onChanged: (val) {
                                          final parsed = int.tryParse(val) ?? 1;
                                          setState(() => r.count = parsed);
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Nomor Kamar',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                TextFormField(
                                  key: ValueKey('num_${r.hashCode}'),
                                  initialValue: r.roomNumbers,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: 'Ketik nomor awal, misal: 1 atau 101',
                                    hintStyle: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  onChanged: (val) =>
                                      setState(() => r.roomNumbers = val),
                                ),
                                if (r.count > 0 &&
                                    r.roomNumbers.trim().isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Builder(
                                    builder: (_) {
                                      final previewList =
                                          _generateSequentialRoomNumbers(
                                        r.roomNumbers,
                                        r.count,
                                      );
                                      if (previewList.isEmpty) {
                                        return const SizedBox.shrink();
                                      }
                                      return Row(
                                        children: [
                                          const Icon(
                                            Icons.auto_awesome_rounded,
                                            size: 12,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              'Otomatis: ${previewList.join(', ')}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF1D4ED8),
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Text(
                                  'Harga Sewa: ',
                                  style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('price_${r.hashCode}'),
                                    initialValue:
                                        _RupiahInputFormatter.formatNumber(
                                      r.price,
                                    ),
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      _RupiahInputFormatter(),
                                    ],
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1D4ED8),
                                    ),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      prefixText: 'Rp ',
                                      prefixStyle: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1D4ED8),
                                      ),
                                      suffixText: '/bln',
                                      suffixStyle: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF94A3B8),
                                      ),
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                    ),
                                    onChanged: (val) {
                                      final parsed =
                                          CurrencyFormatter.parseDigits(val);
                                      r.price = parsed ?? 0;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (idx > 0)
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _roomTypes.removeAt(idx);
                                      });
                                    },
                                    child: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF94A3B8)),
                                  )
                                else
                                  const Icon(Icons.lock_outline, size: 16, color: Color(0xFF94A3B8)),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),

                    // Tombol + Tambah Tipe Kamar
                    InkWell(
                      onTap: () {
                        setState(() {
                          _roomTypes.add(
                            _RoomTypeEntry(
                              name: 'Kamar Baru',
                              count: 2,
                              price: 1800000,
                              roomNumbers: '401 - 402',
                            ),
                          );
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFBFDBFE),
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              '+ Tambah Tipe Kamar Lainnya',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Field 5: Foto Properti Kos Utama (Opsional - Kamera/Galeri)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.camera_alt_outlined, size: 15, color: Color(0xFF1D4ED8)),
                            SizedBox(width: 6),
                            Text(
                              'Foto Properti Kos Utama',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Opsional',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _isPickingPhoto
                          ? null
                          : () async {
                              setState(() => _isPickingPhoto = true);
                              try {
                                final picked =
                                    await ImageProofHelper.pickAndCompress(
                                  context,
                                );
                                if (picked != null && mounted) {
                                  setState(() {
                                    _selectedPhoto = picked.dataUri;
                                  });
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Gagal memuat foto: $e'),
                                      backgroundColor: AppColors.danger,
                                    ),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _isPickingPhoto = false);
                                }
                              }
                            },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDCE7FE)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _isPickingPhoto
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF1D4ED8),
                                ),
                              )
                            : Builder(
                                builder: (_) {
                                  final bytes = ImageProofHelper.decodeDataUri(
                                    _selectedPhoto,
                                  );
                                  if (bytes == null) {
                                    return const Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            size: 28,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Unggah Foto Properti Kos',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1D4ED8),
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Pilih dari Kamera atau Galeri (JPG/PNG)',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  return Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.memory(bytes, fit: BoxFit.cover),
                                      Positioned(
                                        bottom: 8,
                                        right: 8,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            InkWell(
                                              onTap: () => setState(
                                                () => _selectedPhoto = null,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 5,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red
                                                      .withValues(alpha: 0.85),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: const Text(
                                                  'Hapus',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.65),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.photo_camera_outlined,
                                                    size: 14,
                                                    color: Colors.white,
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'Ganti Foto',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol Bawah (Simpan)
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                ),
                child: ElevatedButton.icon(
                  onPressed: () {
                    final existing = widget.initialProperty;
                    final cleanedName = _nameController.text.trim();
                    final cleanedAddress = _addressController.text.trim();
                    if (cleanedName.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Nama properti kos wajib diisi.'),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                      return;
                    }
                    final savedKos = KosPropertyItem(
                      id: existing?.id ??
                          'kos-${DateTime.now().millisecondsSinceEpoch}',
                      name: cleanedName,
                      type: _selectedType == 'Putri'
                          ? 'Khusus Putri'
                          : _selectedType,
                      address: cleanedAddress.isEmpty ? '-' : cleanedAddress,
                      totalRooms: _totalRooms,
                      occupiedRooms: existing?.occupiedRooms ?? 0,
                      monthlyRevenueText: existing?.monthlyRevenueText ?? 'Rp 0',
                      status: existing?.status ?? 'Aktif Digunakan',
                      statusColorType: existing?.statusColorType ?? 'active',
                      isVerified: existing?.isVerified ?? true,
                      bannerColor:
                          existing?.bannerColor ?? const Color(0xFF2563EB),
                      imageAsset: _selectedPhoto,
                      roomTypes: _roomTypes
                          .map(
                            (r) {
                              final expanded = _generateSequentialRoomNumbers(
                                r.roomNumbers,
                                r.count,
                              );
                              return KosRoomTypeConfig(
                                name: r.name,
                                count: r.count,
                                price: r.price,
                                roomNumbers: expanded.isNotEmpty
                                    ? expanded.join(', ')
                                    : r.roomNumbers,
                              );
                            },
                          )
                          .toList(),
                    );
                    widget.onSaved(savedKos);
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 18, color: Colors.white),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan & Daftarkan Kos',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    minimumSize: const Size(double.infinity, 46),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Menghasilkan daftar nomor kamar berurutan otomatis berdasarkan input awal & jumlah kamar.
/// Contoh:
/// - `raw = '1'`, `count = 4` -> `['1', '2', '3', '4']`
/// - `raw = '101'`, `count = 4` -> `['101', '102', '103', '104']`
/// - `raw = 'A1'`, `count = 3` -> `['A1', 'A2', 'A3']`
List<String> _generateSequentialRoomNumbers(String raw, int count) {
  if (count <= 0) return const <String>[];
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const <String>[];

  // 1. Jika input berupa satu nomor awal (misal: "1", "101", "A1")
  final singleStartMatch = RegExp(r'^([A-Za-z]*)(\d+)$').firstMatch(trimmed);
  if (singleStartMatch != null) {
    final prefix = singleStartMatch.group(1) ?? '';
    final digitsStr = singleStartMatch.group(2)!;
    final start = int.tryParse(digitsStr) ?? 1;
    final padWidth =
        digitsStr.startsWith('0') && digitsStr.length > 1 ? digitsStr.length : 0;
    return List<String>.generate(count, (i) {
      final numStr = padWidth > 0
          ? (start + i).toString().padLeft(padWidth, '0')
          : '${start + i}';
      return '$prefix$numStr';
    });
  }

  // 2. Jika input berupa rentang (misal: "101 - 104")
  final rangeMatch =
      RegExp(r'^([A-Za-z]*)(\d+)\s*[-–]\s*([A-Za-z]*)(\d+)$').firstMatch(trimmed);
  if (rangeMatch != null) {
    final prefix = rangeMatch.group(1) ?? '';
    final start = int.tryParse(rangeMatch.group(2)!) ?? 1;
    return List<String>.generate(count, (i) => '$prefix${start + i}');
  }

  // 3. Jika input dipisahkan koma/spasi (misal: "101, 105") -> lanjutkan berurutan bila kurang
  final tokens = trimmed
      .split(RegExp(r'[,;\s]+'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .take(count)
      .toList();

  if (tokens.isNotEmpty && tokens.length < count) {
    final lastMatch = RegExp(r'^([A-Za-z]*)(\d+)$').firstMatch(tokens.last);
    if (lastMatch != null) {
      final prefix = lastMatch.group(1) ?? '';
      var nextNum = (int.tryParse(lastMatch.group(2)!) ?? 0) + 1;
      while (tokens.length < count) {
        final candidate = '$prefix$nextNum';
        nextNum++;
        if (!tokens.contains(candidate)) {
          tokens.add(candidate);
        }
      }
    }
  }
  return tokens;
}

class _RoomTypeEntry {
  _RoomTypeEntry({
    required this.name,
    required this.count,
    required this.price,
    this.roomNumbers = '',
  });

  String name;
  int count;
  int price;
  String roomNumbers;
}

/// Memformat angka input dengan pemisah ribuan titik secara otomatis (cth. 1.500.000).
class _RupiahInputFormatter extends TextInputFormatter {
  static String formatNumber(int number) {
    final digits = number.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final parsed = int.tryParse(digitsOnly) ?? 0;
    final formatted = formatNumber(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
