import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../profile/domain/angkatan.dart';
import '../../../profile/domain/prodi.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../../domain/user_profile.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import '../widgets/step_progress.dart';
import '../../../../shared/widgets/app_icons.dart';

enum _UsernameStatus { idle, invalid, checking, available, taken }

/// Pilihan angkatan: 4 tahun terakhir sampai tahun berjalan (mengikuti tanggal
/// perangkat). Angkatan yang lebih lama bisa diubah di Edit Profil.
final List<int> _angkatanOptions = angkatanChoices(count: 4);

/// Label tombol mengikuti desain ("Verifikasi"). Ganti ke 'Selesai' bila
/// tombol ini seharusnya berbunyi lain.
const String _submitLabel = 'Verifikasi';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _username = TextEditingController();
  Timer? _debounce;

  _UsernameStatus _usernameStatus = _UsernameStatus.idle;
  String? _usernameError;
  String? _nameError;
  Prodi? _prodi;
  int? _angkatan;
  String? _avatarPath;
  String? _formError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    final local = (auth.pendingEmail ?? '').split('@').first;

    _username.text = _usernameFromEmail(local);
    _name.text = _nameFromEmail(local);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (ref.read(authControllerProvider).pendingEmail == null) {
        context.go(AuthRoutes.login);
        return;
      }
      _onUsernameChanged(_username.text);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  // ---- Prefill dari email ------------------------------------------------

  String _usernameFromEmail(String local) {
    var u = local
        .toLowerCase()
        .replaceAll('.', '_')
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (u.length > AppConstants.usernameMax) {
      u = u.substring(0, AppConstants.usernameMax);
    }
    return u.length >= AppConstants.usernameMin ? u : '';
  }

  /// "fajar.kurniawan" -> "Fajar Kurniawan".
  String _nameFromEmail(String local) {
    final words = local
        .split(RegExp(r'[._\-+]+'))
        .map((w) => w.replaceAll(RegExp(r'[^A-Za-z]'), ''))
        .where((w) => w.isNotEmpty);
    return words
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  /// Inisial untuk avatar: huruf pertama dari dua kata pertama nama.
  String get _initials {
    final words = _name.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      return UserProfile.initialsOf(
        Validators.normalizeUsername(_username.text),
      );
    }
    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  // ---- Username ------------------------------------------------------------

  void _onUsernameChanged(String raw) {
    _debounce?.cancel();
    final value = Validators.normalizeUsername(raw);
    final problem = Validators.username(value);

    if (problem != null) {
      setState(() {
        _usernameStatus = value.isEmpty
            ? _UsernameStatus.idle
            : _UsernameStatus.invalid;
        _usernameError = value.isEmpty ? null : problem;
      });
      return;
    }

    setState(() {
      _usernameStatus = _UsernameStatus.checking;
      _usernameError = null;
    });
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final ok = await ref
          .read(authControllerProvider.notifier)
          .isUsernameAvailable(value);
      if (!mounted || value != Validators.normalizeUsername(_username.text)) {
        return;
      }
      setState(() {
        _usernameStatus = ok
            ? _UsernameStatus.available
            : _UsernameStatus.taken;
        _usernameError = ok ? null : 'Username sudah dipakai';
      });
    });
  }

  Widget? _usernameSuffix() {
    switch (_usernameStatus) {
      case _UsernameStatus.checking:
        return const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AuthColors.blue,
          ),
        );
      case _UsernameStatus.available:
        return Text(
          'Tersedia',
          style: authText(
            size: 13.5,
            weight: FontWeight.w700,
            color: AuthColors.success,
          ),
        );
      case _UsernameStatus.idle:
      case _UsernameStatus.invalid:
      case _UsernameStatus.taken:
        return null;
    }
  }

  // ---- Foto profil -----------------------------------------------------------

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickAvatar() async {
    FocusScope.of(context).unfocus();
    final choice = await showGlassSheet<String>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const WIcon(Icons.photo_camera_outlined),
            title: const Text('Ambil foto'),
            onTap: () => Navigator.of(ctx).pop('camera'),
          ),
          ListTile(
            leading: const WIcon(Icons.photo_library_outlined),
            title: const Text('Pilih dari galeri'),
            onTap: () => Navigator.of(ctx).pop('gallery'),
          ),
          if (_avatarPath != null)
            ListTile(
              leading: const WIcon(
                Icons.delete_outline_rounded,
                color: AuthColors.error,
              ),
              title: const Text(
                'Hapus foto',
                style: TextStyle(color: AuthColors.error),
              ),
              onTap: () => Navigator.of(ctx).pop('remove'),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
    if (choice == null || !mounted) {
      return;
    }

    if (choice == 'remove') {
      setState(() => _avatarPath = null);
      return;
    }

    try {
      final picked = await ImagePicker().pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) {
        return;
      }

      if (!Validators.isAllowedImagePath(picked.name)) {
        _snack('Format foto harus JPG, PNG, atau WebP');
        return;
      }
      final size = await picked.length(); // aman di web & Android
      if (!mounted) {
        return;
      }
      if (size > AppConstants.maxAvatarBytes) {
        _snack('Ukuran foto maksimal 5 MB');
        return;
      }
      setState(() => _avatarPath = picked.path);
    } catch (_) {
      if (mounted) {
        _snack('Tidak bisa membuka kamera/galeri. Periksa izin aplikasi.');
      }
    }
  }

  // ---- Jurusan ---------------------------------------------------------------

  Future<void> _pickProdi() async {
    FocusScope.of(context).unfocus();
    List<Prodi> list;
    try {
      list = await ref.read(prodiListProvider.future);
    } catch (_) {
      ref.invalidate(prodiListProvider);
      if (mounted) {
        setState(
          () => _formError = 'Daftar jurusan gagal dimuat. Periksa koneksimu.',
        );
      }
      return;
    }
    if (list.isEmpty || !mounted) {
      return;
    }
    final result = await showOptionPicker(
      context,
      title: 'Pilih jurusan',
      options: [for (final p in list) p.name],
      selected: _prodi?.name,
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() {
      _prodi = list.firstWhere((p) => p.name == result);
      _formError = null;
    });
  }

  // ---- Kirim -----------------------------------------------------------------

  void _back() {
    ref.read(authControllerProvider.notifier).cancelPending();
    context.go(AuthRoutes.login);
  }

  /// Memeriksa isian; mengembalikan pesan masalah pertama atau null.
  String? _validate() {
    final name = _name.text.trim();
    if (name.length < 2) {
      _nameError = 'Isi nama tampilanmu (minimal 2 huruf)';
      return _nameError;
    }
    _nameError = null;
    if (_usernameStatus == _UsernameStatus.checking) {
      return 'Tunggu sebentar, username sedang dicek';
    }
    if (_usernameStatus != _UsernameStatus.available) {
      return _usernameError ?? 'Isi username yang valid';
    }
    if (_prodi == null) {
      return 'Pilih jurusanmu';
    }
    if (_angkatan == null) {
      return 'Pilih angkatanmu';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    FocusScope.of(context).unfocus();
    final problem = _validate();
    if (problem != null) {
      setState(() => _formError = problem);
      return;
    }

    setState(() {
      _submitting = true;
      _formError = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .completeProfile(
            username: Validators.normalizeUsername(_username.text),
            // Persetujuan diberikan di layar sebelumnya ("Dengan masuk, kamu
            // setuju dengan Syarat & Ketentuan dan Kebijakan Privasi").
            acceptedTerms: true,
            displayName: _name.text.trim(),
            prodiId: _prodi?.id,
            angkatan: _angkatan,
            avatarPath: _avatarPath,
          );
      if (!mounted) {
        return;
      }
      context.go(AuthRoutes.home);
    } on AuthException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _formError = e.message;
        if (e.code == 'username_taken') {
          _usernameStatus = _UsernameStatus.taken;
          _usernameError = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inputStyle = authText(
      size: 16,
      weight: FontWeight.w600,
      color: AuthColors.navy,
    );
    final labelStyle = authText(
      size: 14,
      weight: FontWeight.w800,
      color: AuthColors.navy,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: kAuthOverlay,
        child: Scaffold(
          backgroundColor: AuthColors.page,
          body: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 36, 0),
                    child: StepProgressHeader(
                      current: 2,
                      total: 2,
                      onBack: _back,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 31),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kenalan dulu, yuk',
                          style: authText(
                            size: 30,
                            weight: FontWeight.w800,
                            color: AuthColors.navy,
                            letterSpacing: -0.7,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ini hanya sekali, pertama kali kamu masuk. Jurusan dan angkatan tampil di profil sebagai tanda terpercaya.',
                          style: authText(
                            size: 15,
                            weight: FontWeight.w500,
                            color: AuthColors.ink,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: _AvatarPicker(
                      initials: _initials,
                      imagePath: _avatarPath,
                      onTap: _pickAvatar,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 31),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Nama tampilan', style: labelStyle),
                        const SizedBox(height: 8),
                        AuthPillField(
                          controller: _name,
                          icon: Icons.person_outline_rounded,
                          iconColor: AuthColors.ink,
                          hintText: 'Nama lengkapmu',
                          textStyle: inputStyle,
                          hintStyle: inputStyle.copyWith(
                            color: AuthColors.ink.withValues(alpha: 0.5),
                          ),
                          borderColor: AuthColors.outline,
                          borderWidth: 1.5,
                          height: 50,
                          keyboardType: TextInputType.name,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(40),
                          ],
                          errorText: _nameError,
                          onChanged: (_) => setState(() {
                            _nameError = null;
                            _formError = null;
                          }),
                        ),
                        const SizedBox(height: 18),
                        Text('Username', style: labelStyle),
                        const SizedBox(height: 8),
                        AuthPillField(
                          controller: _username,
                          icon: Icons.person_outline_rounded,
                          iconColor: AuthColors.ink,
                          prefixText: '@',
                          hintText: 'username',
                          textStyle: inputStyle,
                          hintStyle: inputStyle.copyWith(
                            color: AuthColors.ink.withValues(alpha: 0.5),
                          ),
                          borderColor: AuthColors.outline,
                          borderWidth: 1.5,
                          height: 50,
                          keyboardType: TextInputType.text,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9_]'),
                            ),
                            LowerCaseTextFormatter(),
                            LengthLimitingTextInputFormatter(
                              AppConstants.usernameMax,
                            ),
                          ],
                          suffix: _usernameSuffix(),
                          errorText: _usernameError,
                          onChanged: (v) {
                            _formError = null;
                            _onUsernameChanged(v);
                          },
                        ),
                        const SizedBox(height: 18),
                        Text('Jurusan', style: labelStyle),
                        const SizedBox(height: 8),
                        AuthSelectField(
                          icon: Icons.verified_user_outlined,
                          hintText: 'Pilih jurusan',
                          value: _prodi?.name,
                          onTap: _pickProdi,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(left: 38),
                    child: Text(
                      'Angkatan',
                      style: authText(
                        size: 16,
                        weight: FontWeight.w600,
                        color: AuthColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 34),
                    child: Row(
                      children: [
                        for (var i = 0; i < _angkatanOptions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _YearChip(
                              year: _angkatanOptions[i],
                              selected: _angkatan == _angkatanOptions[i],
                              onTap: () => setState(() {
                                _angkatan = _angkatanOptions[i];
                                _formError = null;
                              }),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),
                  if (_formError != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(34, 0, 34, 12),
                      child: Center(
                        child: Text(
                          _formError!,
                          textAlign: TextAlign.center,
                          style: authText(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: AuthColors.error,
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 50),
                    child: Center(
                      child: Text(
                        'Nama dan foto diambil dari akun kampusmu. Bisa diubah nanti di Profil.',
                        textAlign: TextAlign.center,
                        style: authText(
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: AuthColors.ink,
                          height: 1.75,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: AuthPrimaryButton(
                      label: _submitLabel,
                      height: 54,
                      loading: _submitting,
                      onPressed: _submit,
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
}

/// Avatar bulat (isi krem, garis biru) + tombol kamera di dalam pojok kanan bawah.
class _AvatarPicker extends StatelessWidget {
  const _AvatarPicker({
    required this.initials,
    required this.imagePath,
    required this.onTap,
  });

  final String initials;
  final String? imagePath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 111.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AuthColors.creamSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: AuthColors.outline, width: 2),
                ),
                child: imagePath == null
                    ? Text(
                        initials,
                        style: authText(
                          size: 32,
                          weight: FontWeight.w800,
                          color: AuthColors.blue,
                        ),
                      )
                    : ClipOval(
                        child: UserAvatar(
                          initials: initials,
                          imagePath: imagePath,
                          size: size - 4,
                          glass: false,
                        ),
                      ),
              ),
            ),
          ),
          Positioned(
            right: 5,
            bottom: 5,
            child: Semantics(
              button: true,
              label: 'Ubah foto profil',
              child: GestureDetector(
                onTap: onTap,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0C3392),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const WIcon(
                    Icons.photo_camera_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _YearChip extends StatelessWidget {
  const _YearChip({
    required this.year,
    required this.selected,
    required this.onTap,
  });

  final int year;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFF073696) : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? const Color(0xFF073696) : AuthColors.outline,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 50,
          child: Center(
            child: Text(
              '$year',
              style: authText(
                size: 16,
                weight: FontWeight.w800,
                color: selected ? Colors.white : AuthColors.digit,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
