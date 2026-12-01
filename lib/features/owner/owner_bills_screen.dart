import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/image_proof_helper.dart';
import '../../models/bill_model.dart';
import '../../models/kos_settings_model.dart';
import '../../models/user_model.dart';
import '../../providers/announcements_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bills_provider.dart';
import '../../providers/kos_settings_provider.dart';
import 'owner_create_bill_dialog.dart';

part 'widgets/owner_bills_header.dart';
part 'widgets/owner_bills_summary_cards.dart';
part 'widgets/owner_bills_sections.dart';
part 'widgets/owner_bills_overdue_paid_sections.dart';
part 'widgets/owner_bills_dialogs.dart';

/// Layar manajemen dan verifikasi tagihan khusus peran `pemilik`.
class OwnerBillsScreen extends ConsumerStatefulWidget {
  const OwnerBillsScreen({
    super.key,
    this.owner,
    this.kosName = 'Kos Saya',
    this.onNavigateTab,
    this.onEditProfile,
    this.onOpenKosSwitcher,
    this.onOpenNotifications,
  });

  final UserModel? owner;
  final String kosName;
  final ValueChanged<int>? onNavigateTab;
  final VoidCallback? onEditProfile;
  final VoidCallback? onOpenKosSwitcher;
  final VoidCallback? onOpenNotifications;

  @override
  ConsumerState<OwnerBillsScreen> createState() => _OwnerBillsScreenState();
}

class _OwnerBillsScreenState extends ConsumerState<OwnerBillsScreen> {
  static const List<String> _fullIndoMonths = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  late String _selectedMonth = _currentMonthLabel();
  DateTimeRange? _selectedDateRange;
  int _selectedSegment = 0; // 0 = Semua/Verifikasi, 1 = Belum Lunas, 2 = Lunas

  static String _currentMonthLabel() {
    final now = DateTime.now();
    return '${_fullIndoMonths[now.month - 1]} ${now.year}';
  }

  static List<String> get _months {
    final now = DateTime.now();
    return List<String>.generate(7, (i) {
      final dt = DateTime(now.year, now.month - 3 + i);
      return '${_fullIndoMonths[dt.month - 1]} ${dt.year}';
    });
  }

  final List<_BankAccountItem> _bankAccounts = [];
  bool _hasSyncedBanksFromFirestore = false;

  (Color, Color) _bankColorsForName(String name) {
    final upper = name.toUpperCase();
    if (upper.contains('BCA')) {
      return (const Color(0xFF2563EB), const Color(0xFFEFF6FF));
    }
    if (upper.contains('BNI')) {
      return (const Color(0xFFEA580C), const Color(0xFFFFF7ED));
    }
    if (upper.contains('BRI')) {
      return (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE));
    }
    if (upper.contains('MANDIRI')) {
      return (const Color(0xFFB45309), const Color(0xFFFEF3C7));
    }
    return (const Color(0xFF0F766E), const Color(0xFFECFDF5));
  }

  void _updateState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  Future<void> _persistBankAccounts() async {
    final current =
        ref.read(kosSettingsStreamProvider).asData?.value ??
        KosSettingsModel.empty;
    final activeBanks = _bankAccounts
        .where((a) => a.isActive)
        .map(
          (a) => KosBankAccount(
            bankName: a.bankName,
            accountNumber: a.accountNumber,
            accountHolder: a.accountHolder,
          ),
        )
        .toList();
    await ref
        .read(kosSettingsControllerProvider.notifier)
        .saveSettings(
          current.copyWith(kosName: widget.kosName, bankAccounts: activeBanks),
        );
  }

  static const _shortMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _formatDateShort(DateTime d) =>
      '${d.day} ${_shortMonths[d.month - 1]} ${d.year}';

  String get _periodDisplayLabel {
    if (_selectedDateRange != null) {
      final start = _selectedDateRange!.start;
      final end = _selectedDateRange!.end;
      if (start.year == end.year) {
        return '${start.day} ${_shortMonths[start.month - 1]} - ${_formatDateShort(end)}';
      }
      return '${_formatDateShort(start)} - ${_formatDateShort(end)}';
    }
    return _selectedMonth;
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime(2030, 12, 31),
      initialDateRange:
          _selectedDateRange ??
          DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
      helpText: 'Pilih Rentang Tanggal Tagihan',
      saveText: 'Terapkan',
      cancelText: 'Batal',
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1D4ED8),
              onPrimary: Colors.white,
              secondary: Color(0xFFDBEAFE),
              onSecondary: Color(0xFF1D4ED8),
              surface: Colors.white,
              onSurface: Color(0xFF1E293B),
            ),
            datePickerTheme: const DatePickerThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: Color(0xFF1D4ED8),
              headerForegroundColor: Colors.white,
              rangeSelectionBackgroundColor: Color(0xFFDBEAFE),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF1D4ED8),
              ),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDateRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final kosSettingsAsync = ref.watch(kosSettingsStreamProvider);
    final kosSettings = kosSettingsAsync.asData?.value;
    if (!_hasSyncedBanksFromFirestore && kosSettings != null) {
      _hasSyncedBanksFromFirestore = true;
      _bankAccounts
        ..clear()
        ..addAll(
          kosSettings.bankAccounts.map((b) {
            final colors = _bankColorsForName(b.bankName);
            return _BankAccountItem(
              bankName: b.bankName,
              accountNumber: b.accountNumber,
              accountHolder: b.accountHolder,
              iconColor: colors.$1,
              iconBg: colors.$2,
            );
          }),
        );
    }

    final bills =
        ref.watch(ownerBillsStreamProvider).asData?.value ??
        const <BillModel>[];

    final pendingBills = bills
        .where((b) => b.status == BillStatuses.menungguVerifikasi)
        .toList();
    final unpaidBills = bills
        .where((b) => b.status == BillStatuses.belumBayar)
        .toList();
    final paidBills = bills
        .where((b) => b.status == BillStatuses.lunas)
        .toList();

    final totalCashIn = paidBills.fold<int>(0, (sum, b) => sum + b.amount);
    final paidCount = paidBills.length;

    final pendingAmount = pendingBills.fold<int>(0, (sum, b) => sum + b.amount);
    final pendingCount = pendingBills.length;

    final unpaidAmount = unpaidBills.fold<int>(0, (sum, b) => sum + b.amount);
    final unpaidCount = unpaidBills.length;
    final unpaidTenantCount = unpaidBills
        .map((b) => b.tenantUid.isNotEmpty ? b.tenantUid : b.roomId)
        .toSet()
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_owner_create_bill',
        backgroundColor: const Color(0xFF1E3A8A),
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        onPressed: () => showOwnerCreateBillDialog(context, ref),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Terbitkan Tagihan',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(ownerBillsStreamProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              // 1. Header Atas
              _buildHeader(context),
              const SizedBox(height: 12),

              // 2. Pemilih Bulan & Sinkronisasi Realtime
              _buildMonthAndSyncRow(),
              const SizedBox(height: 12),

              // 3. Hero Card Biru: Total Kas Masuk
              _buildTotalCashHeroCard(
                totalCashIn: totalCashIn,
              ),
              const SizedBox(height: 14),

              // 4. Kartu Pembayaran Kos (Rekening BCA, BNI & Scan QRIS Instan)
              _buildPaymentMethodsCard(context),
              const SizedBox(height: 14),

              // 5. Dua Mini Card Ringkasan (Perlu Verifikasi & Belum Dibayar)
              _buildMiniSummaryRow(
                pendingAmount: pendingAmount,
                pendingCount: pendingCount,
                unpaidAmount: unpaidAmount,
                unpaidCount: unpaidTenantCount,
              ),
              const SizedBox(height: 14),

              // 6. Segmented Filter Tabs
              _buildSegmentTabs(
                pendingCount: pendingCount,
                unpaidCount: unpaidCount,
                paidCount: paidCount,
              ),
              const SizedBox(height: 16),

              // 7. Section: Perlu Diverifikasi Segera
              if (_selectedSegment == 0) ...[
                _buildPendingVerificationSection(context, pendingBills),
                const SizedBox(height: 18),
              ],

              // 8. Section: Jatuh Tempo & Menunggak
              if (_selectedSegment == 0 || _selectedSegment == 1) ...[
                _buildOverdueSection(context, unpaidBills),
                const SizedBox(height: 18),
              ],

              // 9. Section: Lunas Terkini
              if (_selectedSegment == 0 || _selectedSegment == 2) ...[
                _buildRecentPaidSection(context, paidBills, paidCount),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
