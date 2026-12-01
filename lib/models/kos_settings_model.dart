/// Model satu item aturan tata tertib kos.
class KosRuleItem {
  const KosRuleItem({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'title': title,
        'description': description,
      };

  factory KosRuleItem.fromMap(Map<String, dynamic> map) {
    return KosRuleItem(
      title: (map['title']?.toString() ?? '').trim(),
      description: (map['description']?.toString() ?? '').trim(),
    );
  }
}

/// Model satu item kontak pengelola / kontak darurat kos.
class KosContactItem {
  const KosContactItem({
    required this.role,
    required this.name,
    required this.phone,
    this.note = '',
  });

  final String role; // misal: 'Pemilik Kos', 'Penjaga Kos', 'Kontak Darurat'
  final String name;
  final String phone;
  final String note;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'role': role,
        'name': name,
        'phone': phone,
        'note': note,
      };

  factory KosContactItem.fromMap(Map<String, dynamic> map) {
    return KosContactItem(
      role: (map['role']?.toString() ?? 'Kontak Darurat').trim(),
      name: (map['name']?.toString() ?? '').trim(),
      phone: (map['phone']?.toString() ?? '').trim(),
      note: (map['note']?.toString() ?? '').trim(),
    );
  }
}

/// Model rekening pembayaran resmi yang diatur oleh pemilik kos.
class KosBankAccount {
  const KosBankAccount({
    required this.bankName,
    required this.accountNumber,
    required this.accountHolder,
  });

  final String bankName;
  final String accountNumber;
  final String accountHolder;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'bankName': bankName,
        'accountNumber': accountNumber,
        'accountHolder': accountHolder,
      };

  factory KosBankAccount.fromMap(Map<String, dynamic> map) {
    return KosBankAccount(
      bankName: (map['bankName']?.toString() ?? '').trim(),
      accountNumber: (map['accountNumber']?.toString() ?? '').trim(),
      accountHolder: (map['accountHolder']?.toString() ?? '').trim(),
    );
  }
}

/// Pengaturan terpusat kos yang dikelola Pemilik dan dibaca real-time oleh Penghuni:
/// tata tertib kos, kontak pemilik/darurat, serta rekening & QRIS pembayaran.
class KosSettingsModel {
  const KosSettingsModel({
    this.kosName = '',
    this.rules = const <KosRuleItem>[],
    this.contacts = const <KosContactItem>[],
    this.bankAccounts = const <KosBankAccount>[],
    this.qrisImageDataUri,
  });

  final String kosName;
  final List<KosRuleItem> rules;
  final List<KosContactItem> contacts;
  final List<KosBankAccount> bankAccounts;
  final String? qrisImageDataUri;

  static const KosSettingsModel empty = KosSettingsModel();

  Map<String, dynamic> toMap() => <String, dynamic>{
        'isSystemSettings': true,
        'kosName': kosName,
        'rules': rules.map((r) => r.toMap()).toList(),
        'contacts': contacts.map((c) => c.toMap()).toList(),
        'bankAccounts': bankAccounts.map((b) => b.toMap()).toList(),
        'qrisImageDataUri': qrisImageDataUri,
      };

  factory KosSettingsModel.fromMap(Map<String, dynamic>? map) {
    if (map == null) return KosSettingsModel.empty;

    final rawRules = map['rules'];
    final rules = rawRules is List
        ? rawRules
            .whereType<Map>()
            .map((e) => KosRuleItem.fromMap(Map<String, dynamic>.from(e)))
            .where((r) => r.title.isNotEmpty)
            .toList()
        : const <KosRuleItem>[];

    final rawContacts = map['contacts'];
    final contacts = rawContacts is List
        ? rawContacts
            .whereType<Map>()
            .map((e) => KosContactItem.fromMap(Map<String, dynamic>.from(e)))
            .where((c) => c.name.isNotEmpty || c.phone.isNotEmpty)
            .toList()
        : const <KosContactItem>[];

    final rawBanks = map['bankAccounts'];
    final bankAccounts = rawBanks is List
        ? rawBanks
            .whereType<Map>()
            .map((e) => KosBankAccount.fromMap(Map<String, dynamic>.from(e)))
            .where((b) => b.bankName.isNotEmpty && b.accountNumber.isNotEmpty)
            .toList()
        : const <KosBankAccount>[];

    final rawQris = map['qrisImageDataUri']?.toString().trim();

    return KosSettingsModel(
      kosName: (map['kosName']?.toString() ?? '').trim(),
      rules: rules,
      contacts: contacts,
      bankAccounts: bankAccounts,
      qrisImageDataUri:
          (rawQris != null && rawQris.isNotEmpty) ? rawQris : null,
    );
  }

  KosSettingsModel copyWith({
    String? kosName,
    List<KosRuleItem>? rules,
    List<KosContactItem>? contacts,
    List<KosBankAccount>? bankAccounts,
    String? qrisImageDataUri,
    bool clearQris = false,
  }) {
    return KosSettingsModel(
      kosName: kosName ?? this.kosName,
      rules: rules ?? this.rules,
      contacts: contacts ?? this.contacts,
      bankAccounts: bankAccounts ?? this.bankAccounts,
      qrisImageDataUri:
          clearQris ? null : (qrisImageDataUri ?? this.qrisImageDataUri),
    );
  }
}
