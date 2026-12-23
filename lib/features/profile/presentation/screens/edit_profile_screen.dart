import 'package:wts/core/router/nav_collapse.dart';
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/avatar_style.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../../shared/widgets/wts_back_button.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/domain/user_profile.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/widgets/prodi_sheet.dart';
import '../../domain/prodi.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/profile_header.dart' show ProfileCover;
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/wts_dialog.dart';
import 'package:wts/core/l10n/tr_text.dart';

enum _NameStatus { unchanged, invalid, checking, available, taken }

const _kBlue = Color(0xFF2563EB);
const _kInk = Color(0xFF0F172A);
const _kSlate = Color(0xFF64748B);
const _kBioMax = 120;
const _kNameMax = 40;

/// Edit Profil (sesuai desain): sampul + foto, nama tampilan, username
/// (1x per 30 hari), jurusan, bio. Menutup dengan `true` bila tersimpan.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final UserProfile _user = ref.read(authControllerProvider).user!;
  late final TextEditingController _display = TextEditingController(
    text: _user.displayName ?? '',
  );
  late final TextEditingController _username = TextEditingController(
    text: _user.username,
  );
  late final TextEditingController _bio = TextEditingController(
    text: _user.bio ?? '',
  );
  late Prodi? _prodi = findFakeProdi(_user.prodiId);
  late String? _avatarPath = _user.avatarPath;
  late String? _coverPath = _user.coverPath;

  Timer? _debounce;
  _NameStatus _nameStatus = _NameStatus.unchanged;
  String? _nameError;
  String? _formError;
  bool _saving = false;

  DateTime? get _unlockAt => _user.usernameUnlockAt(DateTime.now());
  bool get _locked => _unlockAt != null;

  @override
  void dispose() {
    _debounce?.cancel();
    _display.dispose();
    _username.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _onUsername(String raw) {
    _debounce?.cancel();
    final value = Validators.normalizeUsername(raw);
    if (value == _user.username) {
      setState(() {
        _nameStatus = _NameStatus.unchanged;
        _nameError = null;
      });
      return;
    }
    final problem = Validators.username(value);
    if (problem != null) {
      setState(() {
        _nameStatus = _NameStatus.invalid;
        _nameError = problem;
      });
      return;
    }
    setState(() {
      _nameStatus = _NameStatus.checking;
      _nameError = null;
    });
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final ok = await ref
          .read(authControllerProvider.notifier)
          .isUsernameAvailable(value);
      if (!mounted || value != Validators.normalizeUsername(_username.text)) {
        return;
      }
      setState(() {
        _nameStatus = ok ? _NameStatus.available : _NameStatus.taken;
        _nameError = ok ? null : 'Username sudah dipakai';
      });
    });
  }

  Future<void> _pickProdi() async {
    FocusScope.of(context).unfocus();
    final result = await showProdiSheet(context, selected: _prodi);
    if (result == null || !mounted) return;
    setState(() => _prodi = result);
  }

  Future<void> _pickPhoto() async {
    final pick = await pickAvatar(context, canRemove: _avatarPath != null);
    if (pick != null && mounted) setState(() => _avatarPath = pick.path);
  }

  Future<void> _pickCover() async {
    final pick = await pickAvatar(context, canRemove: _coverPath != null);
    if (pick != null && mounted) setState(() => _coverPath = pick.path);
  }

  bool get _changed =>
      _display.text.trim() != (_user.displayName ?? '') ||
      Validators.normalizeUsername(_username.text) != _user.username ||
      _prodi?.id != _user.prodiId ||
      _bio.text.trim() != (_user.bio ?? '') ||
      _avatarPath != _user.avatarPath ||
      _coverPath != _user.coverPath;

  bool get _canSave {
    if (_saving || !_changed || Validators.bio(_bio.text) != null) {
      return false;
    }
    return _nameStatus == _NameStatus.unchanged ||
        _nameStatus == _NameStatus.available;
  }

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _formError = null;
    });
    try {
      final bio = _bio.text.trim();
      await ref.read(authControllerProvider.notifier).updateProfile(
            username: Validators.normalizeUsername(_username.text),
            displayName: _display.text.trim(),
            prodiId: _prodi?.id,
            bio: bio.isEmpty ? null : bio,
            avatarPath: _avatarPath,
            coverPath: _coverPath ?? '',
          );
      if (mounted) Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = e.message;
        if (e.code == 'username_taken') {
          _nameStatus = _NameStatus.taken;
          _nameError = e.message;
        }
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showGlassDialog<bool>(
      context: context,
      builder: (ctx) => WtsDialog(
        title: 'Buang perubahan?',
        message: 'Perubahan profilmu belum disimpan dan akan hilang.',
        stacked: true,
        actions: [
          WtsDialogButton(
            label: 'Lanjut edit',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          WtsDialogButton(
            label: 'Buang perubahan',
            style: WtsDialogButtonStyle.outlineDanger,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  InputDecoration _dec({
    String? hint,
    Widget? prefix,
    Widget? suffix,
    bool enabled = true,
  }) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: 1.2),
        );
    return InputDecoration(
      hintText: hint,
      counterText: '',
      filled: true,
      fillColor: enabled ? Colors.white : const Color(0xFFF1F5F9),
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      prefixIcon: prefix,
      prefixIconConstraints: const BoxConstraints(minWidth: 44),
      suffixIcon: suffix,
      suffixIconConstraints: const BoxConstraints(minWidth: 44),
      enabledBorder: b(_kBlue),
      focusedBorder: b(_kBlue),
      disabledBorder: b(const Color(0xFFCBD5E1)),
      errorBorder: b(const Color(0xFFDC2626)),
      focusedErrorBorder: b(const Color(0xFFDC2626)),
    );
  }

  Widget _label(String text, [String? counter]) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _kInk,
                ),
              ),
            ),
            if (counter != null)
              Text(
                counter,
                style: const TextStyle(fontSize: 12.5, color: _kSlate),
              ),
          ],
        ),
      );

  Widget _header(String initials) {
    return SizedBox(
      height: 190,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 112,
            child: ProfileCover(path: _coverPath, radius: 22),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Semantics(
              button: true,
              label: 'Ubah foto sampul',
              child: GestureDetector(
                onTap: _pickCover,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: _kInk,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 4,
            top: 72,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: UserAvatar(
                    initials: initials,
                    imagePath: _avatarPath,
                    size: 84,
                    glass: false,
                    color: AvatarStyle.colorFor(
                      Validators.normalizeUsername(_username.text),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: Semantics(
                    button: true,
                    label: 'Ubah foto profil',
                    child: GestureDetector(
                      onTap: _pickPhoto,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _kBlue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.photo_camera_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unlock = _unlockAt;
    final initials = UserProfile.initialsOf(
      (_display.text.trim().isNotEmpty
          ? _display.text.trim()
          : Validators.normalizeUsername(_username.text)),
    );
    final canSave = _canSave;

    return PopScope(
      canPop: !_changed || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: NavCollapseOnScroll(child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: WtsBackButton(),
                    ),
                    const Text(
                      'Edit Profil',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _kInk,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _header(initials),
                      const SizedBox(height: 8),
                      _label(
                        'Nama tampilan',
                        '${_display.text.characters.length}/$_kNameMax',
                      ),
                      TextField(
                        controller: _display,
                        enabled: !_saving,
                        maxLength: _kNameMax,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(fontSize: 16, color: _kInk),
                        decoration: _dec(
                          hint: 'Nama tampilan',
                          prefix: const Icon(
                            Icons.person_outline_rounded,
                            size: 22,
                            color: _kSlate,
                          ),
                          suffix: _display.text.isEmpty
                              ? null
                              : GestureDetector(
                                  onTap: () => setState(_display.clear),
                                  child: Container(
                                    margin: const EdgeInsets.all(10),
                                    width: 28,
                                    height: 28,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFEEF2F7),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: _kInk,
                                    ),
                                  ),
                                ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 18),
                      _label('Username'),
                      TextField(
                        controller: _username,
                        enabled: !_locked && !_saving,
                        style: const TextStyle(fontSize: 16, color: _kInk),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9_]'),
                          ),
                          LowerCaseTextFormatter(),
                          LengthLimitingTextInputFormatter(
                            AppConstants.usernameMax,
                          ),
                        ],
                        decoration: _dec(
                          hint: 'username',
                          enabled: !_locked,
                          prefix: const Icon(
                            Icons.alternate_email_rounded,
                            size: 20,
                            color: _kSlate,
                          ),
                          suffix: Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: Center(
                              widthFactor: 1,
                              child: _nameSuffix(),
                            ),
                          ),
                        ),
                        onChanged: _onUsername,
                      ),
                      if (_nameError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                          child: Text(
                            _nameError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                        child: Text(
                          unlock != null
                              ? 'Username baru bisa diganti lagi pada ${Fmt.date(unlock)}.'
                              : 'Username hanya bisa diganti 1x per ${AppConstants.usernameChangeCooldownDays} hari.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _kSlate,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _label('Jurusan'),
                      GestureDetector(
                        onTap: _saving ? null : _pickProdi,
                        child: Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _kBlue, width: 1.2),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.school_outlined,
                                size: 22,
                                color: _kSlate,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _prodi?.name ?? 'Pilih jurusan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: _prodi == null ? _kSlate : _kInk,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _kSlate,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _label('Bio', '${_bio.text.characters.length}/$_kBioMax'),
                      TextField(
                        controller: _bio,
                        enabled: !_saving,
                        minLines: 4,
                        maxLines: 6,
                        maxLength: _kBioMax,
                        style: const TextStyle(fontSize: 16, color: _kInk),
                        decoration: _dec(hint: 'Ceritakan sedikit tentangmu'),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 28),
                      if (_formError != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _formError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                canSave ? _kBlue : const Color(0xFFF1F5F9),
                            foregroundColor:
                                canSave ? Colors.white : _kSlate,
                            disabledBackgroundColor: const Color(0xFFF1F5F9),
                            disabledForegroundColor: _kSlate,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: canSave ? _save : null,
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Simpan perubahan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      )),
    );
  }

  Widget _nameSuffix() {
    switch (_nameStatus) {
      case _NameStatus.checking:
        return const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case _NameStatus.available:
        return const Text(
          'Tersedia',
          style: TextStyle(
            fontSize: 13,
            color: Color(0xFF16A34A),
            fontWeight: FontWeight.w700,
          ),
        );
      case _NameStatus.unchanged:
        return const Text(
          'Username kamu',
          style: TextStyle(fontSize: 13, color: _kSlate),
        );
      case _NameStatus.invalid:
      case _NameStatus.taken:
        return const SizedBox.shrink();
    }
  }
}
