part of '../owner_bills_screen.dart';

extension _OwnerBillsDialogs on _OwnerBillsScreenState {
  void _showManagePaymentMethodsSheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    String selectedBank = 'Bank Rakyat Indonesia (BRI)';
    final numberController = TextEditingController();
    final holderController = TextEditingController(
      text: widget.owner?.name ?? 'Hartono Wijaya',
    );

    const bankOptions = <String>[
      'Bank Central Asia (BCA)',
      'Bank Negara Indonesia (BNI)',
      'Bank Rakyat Indonesia (BRI)',
      'Bank Mandiri',
      'Bank Syariah Indonesia (BSI)',
      'GoPay',
      'OVO',
      'DANA',
      'ShopeePay',
    ];

    (Color, Color) bankColors(String name) {
      if (name.contains('BCA') ||
          name.contains('BRI') ||
          name.contains('DANA')) {
        return (const Color(0xFF2563EB), const Color(0xFFEFF6FF));
      } else if (name.contains('BNI') || name.contains('Shopee')) {
        return (const Color(0xFFEA580C), const Color(0xFFFFF7ED));
      } else if (name.contains('Mandiri')) {
        return (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE));
      } else if (name.contains('BSI') || name.contains('GoPay')) {
        return (const Color(0xFF0D9488), const Color(0xFFF0FDFA));
      } else if (name.contains('OVO')) {
        return (const Color(0xFF6D28D9), const Color(0xFFEDE9FE));
      }
      return (const Color(0xFF2563EB), const Color(0xFFEFF6FF));
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (stateContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: DraggableScrollableSheet(
                initialChildSize: 0.78,
                minChildSize: 0.5,
                maxChildSize: 0.92,
                builder: (draggableContext, scrollController) {
                  return Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 10, bottom: 6),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 6, 12, 4),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Pengaturan Pembayaran Kos',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Kelola atau tambahkan rekening bank & e-wallet penerima.',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 20),
                                color: const Color(0xFF64748B),
                                onPressed: () => Navigator.pop(sheetContext),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 12, color: Color(0xFFE2E8F0)),
                        Expanded(
                          child: ListView(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                            children: [
                              // Daftar Metode Pembayaran Saat Ini
                              const Text(
                                'Rekening & E-Wallet Terdaftar',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ..._bankAccounts.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final acc = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: acc.iconBg,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.account_balance_rounded,
                                          size: 16,
                                          color: acc.iconColor,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              acc.bankName,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF1E293B),
                                              ),
                                            ),
                                            Text(
                                              '${acc.accountNumber} ${acc.accountHolder}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF64748B),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: acc.isActive,
                                        activeThumbColor: Colors.white,
                                        activeTrackColor: const Color(
                                          0xFF1D4ED8,
                                        ),
                                        onChanged: (val) {
                                          _updateState(
                                            () => acc.isActive = val,
                                          );
                                          setSheetState(() {});
                                          _persistBankAccounts();
                                        },
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: Color(0xFFDC2626),
                                        ),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        onPressed: () {
                                          _updateState(() {
                                            _bankAccounts.removeAt(idx);
                                          });
                                          setSheetState(() {});
                                          _persistBankAccounts();
                                        },
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 14),

                              // Formulir Tambah Pembayaran Baru
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F6FE),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFDBEAFE),
                                  ),
                                ),
                                child: Form(
                                  key: formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(
                                            Icons.add_card_rounded,
                                            size: 16,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Tambah Metode Pembayaran Baru',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      const Text(
                                        'Pilih Bank / E-Wallet',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      DropdownButtonFormField<String>(
                                        initialValue: selectedBank,
                                        dropdownColor: Colors.white,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF1E293B),
                                        ),
                                        decoration: InputDecoration(
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                        ),
                                        items: bankOptions
                                            .map(
                                              (b) => DropdownMenuItem<String>(
                                                value: b,
                                                child: Text(b),
                                              ),
                                            )
                                            .toList(),
                                        onChanged: (val) {
                                          if (val != null) {
                                            setSheetState(
                                              () => selectedBank = val,
                                            );
                                          }
                                        },
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'Nomor Rekening / No. HP E-Wallet',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      TextFormField(
                                        controller: numberController,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Contoh: 1234-5678-9012',
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF2563EB),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                        validator: (val) =>
                                            (val == null || val.trim().isEmpty)
                                            ? 'Nomor rekening / HP wajib diisi.'
                                            : null,
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'Atas Nama',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF334155),
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      TextFormField(
                                        controller: holderController,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Contoh: Hartono Wijaya',
                                          filled: true,
                                          fillColor: Colors.white,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFFCBD5E1),
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            borderSide: const BorderSide(
                                              color: Color(0xFF2563EB),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                        validator: (val) =>
                                            (val == null || val.trim().isEmpty)
                                            ? 'Nama pemilik rekening wajib diisi.'
                                            : null,
                                      ),
                                      const SizedBox(height: 14),
                                      ElevatedButton.icon(
                                        onPressed: () {
                                          if (!formKey.currentState!
                                              .validate()) {
                                            return;
                                          }
                                          final colors = bankColors(
                                            selectedBank,
                                          );
                                          final rawHolder = holderController
                                              .text
                                              .trim();
                                          final formattedHolder =
                                              rawHolder
                                                  .toLowerCase()
                                                  .startsWith('a.n')
                                              ? rawHolder
                                              : 'a.n $rawHolder';
                                          _updateState(() {
                                            _bankAccounts.add(
                                              _BankAccountItem(
                                                bankName: selectedBank,
                                                accountNumber: numberController
                                                    .text
                                                    .trim(),
                                                accountHolder: formattedHolder,
                                                iconColor: colors.$1,
                                                iconBg: colors.$2,
                                              ),
                                            );
                                          });
                                          numberController.clear();
                                          setSheetState(() {});
                                          _persistBankAccounts();
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '$selectedBank berhasil ditambahkan!',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.add_circle_outline_rounded,
                                          size: 17,
                                          color: Colors.white,
                                        ),
                                        label: const Text(
                                          'Tambah Metode Pembayaran',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF1D4ED8,
                                          ),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          minimumSize: const Size(
                                            double.infinity,
                                            44,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  void _showReceiptImageViewer(BuildContext context, {String? proofUrl}) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.78,
                  minWidth: 280,
                ),
                child: (proofUrl != null && proofUrl.isNotEmpty)
                    ? Builder(
                        builder: (_) {
                          final proofBytes = ImageProofHelper.decodeDataUri(
                            proofUrl,
                          );
                          if (proofBytes != null) {
                            return InteractiveViewer(
                              minScale: 1,
                              maxScale: 3.5,
                              child: Image.memory(
                                proofBytes,
                                fit: BoxFit.contain,
                              ),
                            );
                          }
                          return InteractiveViewer(
                            minScale: 1,
                            maxScale: 3.5,
                            child: Image.network(
                              proofUrl,
                              fit: BoxFit.contain,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  height: 260,
                                  color: Colors.white,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF1D4ED8),
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (_, _, _) => _buildEmptyProofBox(
                                'Gagal memuat foto bukti transfer.',
                              ),
                            ),
                          );
                        },
                      )
                    : _buildEmptyProofBox(
                        'Belum ada foto bukti transfer yang diunggah penghuni.',
                      ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: InkWell(
                onTap: () => Navigator.pop(dialogContext),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyProofBox(String message) {
    return Container(
      width: double.infinity,
      height: 260,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.image_outlined,
              size: 28,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}

class _BankAccountItem {
  _BankAccountItem({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
    required this.iconColor,
    required this.iconBg,
  });

  final String bankName;
  final String accountNumber;
  final String accountHolder;
  final Color iconColor;
  final Color iconBg;
  bool isActive = true;
}
