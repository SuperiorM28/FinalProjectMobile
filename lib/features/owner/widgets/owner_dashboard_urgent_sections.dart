part of '../owner_home_screen.dart';

extension _OwnerDashboardUrgentSections on _OwnerDashboardTab {
  // 5. Perlu Tindakan Cepat (Menunggu Verifikasi & Keluhan Darurat)
  Widget _buildUrgentActionsSection(
    BuildContext context,
    WidgetRef ref, {
    required List<BillModel> pendingBills,
    required List<ComplaintModel> urgentComplaints,
    required int urgentCount,
  }) {
    final hasPendingBill = pendingBills.isNotEmpty;
    final firstPendingBill = hasPendingBill ? pendingBills.first : null;

    final hasUrgentComplaint = urgentComplaints.isNotEmpty;
    final firstUrgentComplaint =
        hasUrgentComplaint ? urgentComplaints.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasPendingBill) ...[
          const Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                color: Color(0xFF0D47E1),
                size: 20,
              ),
              SizedBox(width: 6),
              Text(
                'Verifikasi Pembayaran',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildPaymentActionCard(
            context,
            ref,
            pendingBill: firstPendingBill,
          ),
          const SizedBox(height: 20),
        ],

        const Row(
          children: [
            Icon(
              Icons.support_agent_outlined,
              color: Color(0xFF0D47E1),
              size: 20,
            ),
            SizedBox(width: 6),
            Text(
              'Keluhan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (!hasUrgentComplaint)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: Color(0xFF15803D),
                  size: 24,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Semua Terkendali',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Belum ada keluhan aktif dari penghuni saat ini.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          _buildComplaintActionCard(
            context,
            ref,
            complaint: firstUrgentComplaint,
          ),
      ],
    );
  }

  // Card Verifikasi Pembayaran
  Widget _buildPaymentActionCard(
    BuildContext context,
    WidgetRef ref, {
    BillModel? pendingBill,
  }) {
    final roomNumber = pendingBill?.roomNumber ?? '204';
    final tenantName = pendingBill?.tenantName ?? 'Andi Pratama';
    final amountText = pendingBill != null
        ? CurrencyFormatter.formatRupiah(pendingBill.amount)
        : 'Rp 1.500.000';
    final noteText =
        pendingBill?.paymentNote ?? 'Transfer Bank BCA • $amountText';
    final fileName = 'BCA_Trf_${roomNumber}_${tenantName.split(' ').first}.jpg';
    final periodText = pendingBill != null
        ? 'Sewa Periode ${pendingBill.month}'
        : 'Sewa Periode Nov - Des 2024';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: Color(0xFF2563EB),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamar $roomNumber • $tenantName',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      noteText,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.open_in_new_rounded,
                  size: 18,
                  color: Color(0xFF2563EB),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => onNavigateTab(2),
                tooltip: 'Lihat Detail Tagihan',
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Inner preview box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              children: [
                // Thumbnail Struk
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                    image: pendingBill?.proofUrl != null
                        ? DecorationImage(
                            image: NetworkImage(pendingBill!.proofUrl!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: pendingBill?.proofUrl == null
                      ? const Center(
                          child: Icon(
                            Icons.receipt_long_rounded,
                            color: Color(0xFF64748B),
                            size: 22,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        periodText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  '14 menit lalu',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action Buttons: Tolak & Selesai / Verifikasi
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    if (pendingBill != null) {
                      await ref
                          .read(billsControllerProvider.notifier)
                          .verifyBillPayment(
                              billId: pendingBill.id, approve: false);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Pembayaran ditolak.')),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Tolak',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    if (pendingBill != null) {
                      await ref
                          .read(billsControllerProvider.notifier)
                          .verifyBillPayment(
                              billId: pendingBill.id, approve: true);
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Pembayaran berhasil diverifikasi (Lunas)!'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 17),
                  label: const Text(
                    'Selesai',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Card Keluhan Darurat
  Widget _buildComplaintActionCard(
    BuildContext context,
    WidgetRef ref, {
    ComplaintModel? complaint,
  }) {
    final roomNumber = complaint?.roomNumber ?? '102';
    final tenantName = complaint?.tenantName ?? 'Rina S.';
    final titleText = complaint?.title ?? 'AC Kamar Mati & Meneteskan Air';
    final descText = complaint?.description ??
        'Air AC menetes deras ke kasur sejak jam 2 malam, unit outdoor bunyi berdengung...';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.home_repair_service_outlined,
                  color: Color(0xFFEA580C),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Kamar $roomNumber • $tenantName',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      titleText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Detail box
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF1F5F9)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.ac_unit_rounded,
                      color: Color(0xFF64748B),
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '"$descText"',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF475569),
                      fontStyle: FontStyle.italic,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Action Button: Selesai
          ElevatedButton.icon(
            onPressed: () async {
              if (complaint != null) {
                await ref
                    .read(complaintsControllerProvider.notifier)
                    .updateComplaintStatus(
                      complaintId: complaint.id,
                      newStatus: ComplaintStatuses.selesai,
                    );
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Keluhan berhasil ditandai selesai!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.check_circle_outline, size: 17),
            label: const Text(
              'Selesai',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
