import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_statuses.dart';
import '../../core/constants/firestore_collections.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';

/// Layar pendaftaran akun baru "Daftar Akun KosKu." sesuai desain referensi.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({
    super.key,
    this.initialRole = UserRoles.penghuni,
  });

  final String initialRole;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static const Color _royalBlue = Color(0xFF1347D6);
  static const Color _softBlueBg = Color(0xFFEAF1FF);
  static const Color _pageBg = Color(0xFFF8FAFF);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late String _selectedRole;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = true;
  bool _isGoogleLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = UserRoles.values.contains(widget.initialRole)
        ? widget.initialRole
        : UserRoles.penghuni;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    if (digits.startsWith('62')) return '+$digits';
    if (digits.startsWith('0')) return '+62${digits.substring(1)}';
    return '+62$digits';
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Harap centang persetujuan Syarat & Ketentuan serta Kebijakan Privasi.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final formattedPhone = _normalizePhone(_phoneController.text);

    final success = await ref.read(authControllerProvider.notifier).register(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          phone: formattedPhone,
          role: _selectedRole,
        );

    if (success) {
      TextInput.finishAutofillContext(shouldSave: true);
    }

    if (!mounted) return;

    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final error = ref.read(authControllerProvider).error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error?.toString() ?? 'Pendaftaran akun gagal.'),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  Future<void> _handleGoogleRegister() async {
    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Untuk rilis MVP Android, silakan mendaftar menggunakan formulir Email & Kata Sandi di atas.',
          ),
        ),
      );
      return;
    }

    setState(() => _isGoogleLoading = true);
    try {
      final credential =
          await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      final user = credential.user;
      if (user != null) {
        final userRef = FirebaseFirestore.instance
            .collection(FirestoreCollections.users)
            .doc(user.uid);
        final doc = await userRef.get();
        if (!doc.exists) {
          final newProfile = UserModel(
            uid: user.uid,
            name: user.displayName?.trim().isNotEmpty == true
                ? user.displayName!.trim()
                : 'Pengguna KosKu',
            email: user.email ?? '',
            phone: user.phoneNumber,
            role: _selectedRole,
          );
          await userRef.set(newProfile.toMap());
        }
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final message = e.code == 'operation-not-allowed'
          ? 'Provider Google belum diaktifkan di Firebase Console. Gunakan Email & Kata Sandi.'
          : (e.code == 'popup-closed-by-user'
              ? 'Pendaftaran Google dibatalkan.'
              : 'Gagal mendaftar dengan Google (${e.code}).');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  void _showTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Syarat & Kebijakan Privasi KosKu.',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: const SingleChildScrollView(
          child: Text(
            '1. Data nama, alamat email, dan nomor telepon disimpan secara aman menggunakan layanan Firebase Authentication dan Cloud Firestore.\n\n'
            '2. Akun Pemilik Kos bertanggung jawab atas keakuratan informasi unit kamar, tagihan bulanan, serta verifikasi pembayaran.\n\n'
            '3. Akun Penghuni wajib menggunakan kode undangan resmi dari pemilik kos dan mengunggah informasi pembayaran yang valid.',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF475569),
              height: 1.45,
            ),
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _royalBlue),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildFieldDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 13.5,
      ),
      filled: true,
      fillColor: Colors.white,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8EEF5)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8EEF5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _royalBlue, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading || _isGoogleLoading;
    final isOwnerSelected = _selectedRole == UserRoles.pemilik;

    return Scaffold(
      backgroundColor: _pageBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.commit,
                child: Form(
                  key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Tombol Navigasi Kembali
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: _softBlueBg,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                              color: _royalBlue,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 2. Logo KosKu.
                    Center(
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          size: 34,
                          color: _royalBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3. Judul "Daftar Akun KosKu." dengan titik bulat rapat tanpa spasi
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          height: 32 / 23,
                          letterSpacing: -0.5,
                        ),
                        children: [
                          const TextSpan(
                            text: 'Daftar Akun ',
                            style: TextStyle(color: Color(0xFF0F172A)),
                          ),
                          const TextSpan(
                            text: 'Kos',
                            style: TextStyle(color: Color(0xFF0A2463)),
                          ),
                          const TextSpan(
                            text: 'Ku',
                            style: TextStyle(color: _royalBlue),
                          ),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.baseline,
                            baseline: TextBaseline.alphabetic,
                            child: Container(
                              width: 5.5,
                              height: 5.5,
                              margin: const EdgeInsets.only(left: 1),
                              decoration: const BoxDecoration(
                                color: _royalBlue,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Mulai Kelola & Huni Kos Lebih Mudah, Aman\n& Terintegrasi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.8,
                        color: Color(0xFF64748B),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 4. Kotak Pemilih Peran (Pemilik Kost vs Penghuni)
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _softBlueBg,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _RegisterRoleButton(
                              icon: Icons.apartment_rounded,
                              label: 'Pemilik Kost',
                              isSelected: isOwnerSelected,
                              onTap: isLoading
                                  ? null
                                  : () => setState(() {
                                        _selectedRole = UserRoles.pemilik;
                                      }),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _RegisterRoleButton(
                              icon: Icons.person_outline_rounded,
                              label: 'Penghuni',
                              isSelected: !isOwnerSelected,
                              onTap: isLoading
                                  ? null
                                  : () => setState(() {
                                        _selectedRole = UserRoles.penghuni;
                                      }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 5. Input Nama Lengkap
                    const Text(
                      'Nama Lengkap',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(fontSize: 14),
                      decoration: _buildFieldDecoration(
                        hintText: 'Contoh: Budi Santoso',
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        if (text.length < 3) {
                          return 'Nama lengkap minimal 3 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // 6. Input Nomor WhatsApp / HP (+62 Bendera Indonesia)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nomor WhatsApp / HP',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Text(
                          'Kontak Aktif',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _royalBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontSize: 14),
                      decoration: _buildFieldDecoration(
                        hintText: '81234567890',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 12, right: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const _IndonesiaFlagBadge(),
                              const SizedBox(width: 6),
                              const Text(
                                '+62',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 1,
                                height: 18,
                                color: const Color(0xFFE2E8F0),
                              ),
                            ],
                          ),
                        ),
                        suffixIcon: const Icon(
                          Icons.call_outlined,
                          color: Color(0xFF64748B),
                          size: 19,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Digunakan untuk informasi jatuh tempo & konfirmasi sewa kos.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 7. Input Alamat Email Aktif
                    const Text(
                      'Alamat Email Aktif',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [
                        AutofillHints.username,
                        AutofillHints.email,
                      ],
                      style: const TextStyle(fontSize: 14),
                      decoration: _buildFieldDecoration(
                        hintText: 'contoh@email.com',
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Alamat email wajib diisi.';
                        }
                        if (!text.contains('@') || !text.contains('.')) {
                          return 'Masukkan format email yang valid.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // 8. Input Kata Sandi
                    const Text(
                      'Kata Sandi',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      style: const TextStyle(fontSize: 14),
                      decoration: _buildFieldDecoration(
                        hintText: 'Minimal 8 karakter',
                        prefixIcon: const Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFF64748B),
                            size: 20,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Kata sandi wajib diisi.';
                        }
                        if (value.length < 6) {
                          return 'Kata sandi minimal 6 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // 9. Input Konfirmasi Kata Sandi
                    const Text(
                      'Konfirmasi Kata Sandi',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _handleRegister(),
                      style: const TextStyle(fontSize: 14),
                      decoration: _buildFieldDecoration(
                        hintText: 'Ulangi kata sandi Anda',
                        prefixIcon: const Icon(
                          Icons.lock_clock_outlined,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: const Color(0xFF64748B),
                            size: 20,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Konfirmasi kata sandi wajib diisi.';
                        }
                        if (value != _passwordController.text) {
                          return 'Konfirmasi kata sandi tidak cocok.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // 10. Checkbox Syarat & Ketentuan
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: _agreedToTerms,
                            activeColor: _royalBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            onChanged: (val) {
                              setState(() => _agreedToTerms = val ?? false);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF475569),
                                height: 1.4,
                              ),
                              children: [
                                const TextSpan(text: 'Saya menyetujui '),
                                TextSpan(
                                  text: 'Syarat & Ketentuan',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _royalBlue,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = _showTermsDialog,
                                ),
                                const TextSpan(text: ' serta '),
                                TextSpan(
                                  text: 'Kebijakan Privasi',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _royalBlue,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = _showTermsDialog,
                                ),
                                const TextSpan(text: ' KosKu.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 11. Tombol Utama "Daftar Sekarang ->"
                    SizedBox(
                      height: 50,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: _royalBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 2,
                          shadowColor: _royalBlue.withValues(alpha: 0.35),
                        ),
                        onPressed: isLoading ? null : _handleRegister,
                        child: isLoading && !_isGoogleLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Daftar Sekarang',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward_rounded, size: 19),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 12. Pembatas ATAU DAFTAR DENGAN + Tombol Google
                    const Row(
                      children: [
                        Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'ATAU DAFTAR DENGAN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F172A),
                          side: const BorderSide(color: Color(0xFFE8EEF5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: isLoading ? null : _handleGoogleRegister,
                        child: _isGoogleLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _GoogleRegisterMark(),
                                  SizedBox(width: 10),
                                  Text(
                                    'Daftar dengan Akun Google',
                                    style: TextStyle(
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 13. Tautan Masuk Sekarang & Footer Keamanan
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Sudah punya akun KosKu? ',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: isLoading
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Text(
                              'Masuk Sekarang',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: _royalBlue,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisterRoleButton extends StatelessWidget {
  const _RegisterRoleButton({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const activeBlue = Color(0xFF1347D6);

    return Material(
      color: isSelected ? activeBlue : Colors.transparent,
      borderRadius: BorderRadius.circular(13),
      elevation: isSelected ? 2 : 0,
      shadowColor: activeBlue.withValues(alpha: 0.3),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isSelected ? Colors.white : const Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ikon mini Bendera Merah Putih Indonesia untuk prefix +62.
class _IndonesiaFlagBadge extends StatelessWidget {
  const _IndonesiaFlagBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 14,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 0.6),
      ),
      child: const Column(
        children: [
          Expanded(child: ColoredBox(color: Color(0xFFDC2626), child: SizedBox.expand())),
          Expanded(child: ColoredBox(color: Colors.white, child: SizedBox.expand())),
        ],
      ),
    );
  }
}

class _GoogleRegisterMark extends StatelessWidget {
  const _GoogleRegisterMark();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(18, 18),
      painter: _GoogleRegisterLogoPainter(),
    );
  }
}

class _GoogleRegisterLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.21;
    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.35, 1.65, false, paint);

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.58, false, paint);

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.75, 1.62, false, paint);

    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.15, 0.92, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.5,
        size.height * 0.41,
        size.width * 0.46,
        strokeWidth * 0.92,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
