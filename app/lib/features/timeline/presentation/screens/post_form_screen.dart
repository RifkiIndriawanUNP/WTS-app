import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';

import 'dart:async';

import 'package:wts/core/services/upload_queue.dart';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/post_draft_store.dart';
import '../../data/post_repository.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import '../widgets/image_viewer.dart';
import '../widgets/post_image_gallery.dart';
import '../widgets/post_tag_chip.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/photo_source_sheet.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Layar "Buat Postingan" (dan "Ubah Postingan" bila [editing] diisi).
/// Menutup dengan [Post] hasil (dibuat/diubah), atau null bila dibatalkan.
///
/// Mode ubah: hanya caption yang bisa diganti, dalam 24 jam pertama.
/// Tag, gambar, anonim, dan durasi dikunci (aturan backend).
class PostFormScreen extends ConsumerStatefulWidget {
  const PostFormScreen({super.key, this.editing});

  final Post? editing;

  @override
  ConsumerState<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends ConsumerState<PostFormScreen> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _body = TextEditingController();
  final TextEditingController _link = TextEditingController();
  final TextEditingController _minutes = TextEditingController();

  final List<int> _tagIds = [];
  final List<PostImage> _images = [];
  bool _anonymous = false;
  int _days = PostRules.defaultLifetimeDays;
  DateTime? _deadline;

  bool _submitting = false;
  bool _restoredDraft = false;
  String? _error;
  Timer? _draftTimer;

  bool get _isEdit => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final post = widget.editing;
    if (post != null) {
      final parts = post.parts;
      _title.text = parts.title ?? '';
      _body.text = parts.body;
      _anonymous = post.isAnonymous;
      _tagIds.addAll(post.tags.map((t) => t.id));
      _images.addAll(post.images);
    } else {
      _loadDraft();
      _restoreFailedUpload();
    }
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _title.dispose();
    _body.dispose();
    _link.dispose();
    _minutes.dispose();
    super.dispose();
  }

  // ---- Draf --------------------------------------------------------------

  /// Unggahan sebelumnya gagal: kembalikan gambar & info kuesioner (teksnya
  /// sudah ada di draf perangkat).
  void _restoreFailedUpload() {
    final failed = ref.read(uploadQueueProvider.notifier).takeFailedPost();
    if (failed == null) {
      return;
    }
    _images.addAll(failed.images);
    _deadline = failed.questionnaire?.deadline;
    _minutes.text = failed.questionnaire?.durationMin?.toString() ?? '';
  }

  Future<void> _loadDraft() async {
    final draft = await PostDraftStore.load();
    if (draft == null || !mounted) {
      return;
    }
    setState(() {
      _title.text = draft.title;
      _body.text = draft.body;
      _link.text = draft.link;
      _tagIds
        ..clear()
        ..addAll(draft.tagIds);
      _anonymous = draft.anonymous;
      _days = PostRules.lifetimeDays.contains(draft.days) ? draft.days : _days;
      _restoredDraft = true;
    });
  }

  void _changed() {
    setState(() => _error = null);
    if (_isEdit) {
      return;
    }
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), _saveDraft);
  }

  Future<void> _saveDraft() {
    return PostDraftStore.save(
      PostFormDraft(
        title: _title.text,
        body: _body.text,
        tagIds: List.of(_tagIds),
        anonymous: _anonymous,
        days: _days,
        link: _link.text,
      ),
    );
  }

  Future<void> _discardDraft() async {
    _draftTimer?.cancel();
    await PostDraftStore.clear();
    if (!mounted) {
      return;
    }
    setState(() {
      _title.clear();
      _body.clear();
      _link.clear();
      _tagIds.clear();
      _anonymous = false;
      _days = PostRules.defaultLifetimeDays;
      _restoredDraft = false;
    });
  }

  // ---- Isian -------------------------------------------------------------

  String get _caption => PostRules.compose(_title.text, _body.text);

  bool _isQuestionnaire(List<PostTag> tags) => tags.any(
    (t) => _tagIds.contains(t.id) && t.slug == PostRules.questionnaireSlug,
  );

  String? get _linkError {
    final v = _link.text.trim();
    if (v.isEmpty || RegExp(r'^https?://', caseSensitive: false).hasMatch(v)) {
      return null;
    }
    return 'Tautan harus diawali http:// atau https://';
  }

  String? get _captionError {
    final hasText =
        _title.text.trim().isNotEmpty || _body.text.trim().isNotEmpty;
    if (!hasText) {
      return null; // belum mengetik: jangan tampilkan galat dulu
    }
    return PostRules.validateCaption(_caption);
  }

  bool get _canSubmit {
    if (_submitting || PostRules.validateCaption(_caption) != null) {
      return false;
    }
    if (_isEdit) {
      return _caption != widget.editing!.caption.trim();
    }
    return _tagIds.isNotEmpty &&
        _tagIds.length <= PostRules.maxTags &&
        _linkError == null;
  }

  void _toggleTag(PostTag tag) {
    setState(() {
      if (_tagIds.contains(tag.id)) {
        _tagIds.remove(tag.id);
      } else if (_tagIds.length >= PostRules.maxTags) {
        _snack('Maksimal ${PostRules.maxTags} tag');
        return;
      } else {
        _tagIds.add(tag.id);
      }
    });
    _changed();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  // ---- Gambar ------------------------------------------------------------

  /// Tombol "+": pilih sumber (galeri / kamera) lalu ambil gambar.
  Future<void> _addImages() async {
    FocusScope.of(context).unfocus();
    if (PostRules.maxImages - _images.length <= 0) {
      _snack('Maksimal ${PostRules.maxImages} gambar');
      return;
    }
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) {
      return;
    }
    await _pickImages(source);
  }

  /// Ambil gambar dari [source] (dipakai juga oleh ikon galeri/kamera di
  /// bilah bawah).
  Future<void> _pickImages(ImageSource source) async {
    FocusScope.of(context).unfocus();
    final remaining = PostRules.maxImages - _images.length;
    if (remaining <= 0) {
      _snack('Maksimal ${PostRules.maxImages} gambar');
      return;
    }

    try {
      final picker = ImagePicker();
      List<XFile> picked;
      if (source == ImageSource.camera || remaining == 1) {
        final one = await picker.pickImage(
          source: source,
          maxWidth: 1080,
          maxHeight: 1080,
          imageQuality: 70,
        );
        picked = one == null ? [] : [one];
      } else {
        picked = await picker.pickMultiImage(
          limit: remaining,
          maxWidth: 1080,
          maxHeight: 1080,
          imageQuality: 70,
        );
      }
      if (!mounted || picked.isEmpty) {
        return;
      }

      var rejected = 0;
      final added = <PostImage>[];
      for (final x in picked.take(remaining)) {
        final name = x.name.isNotEmpty ? x.name : x.path;
        if (Validators.isAllowedImagePath(name)) {
          added.add(PostImage(path: x.path));
        } else {
          rejected++;
        }
      }
      setState(() => _images.addAll(added));
      if (rejected > 0) {
        _snack('Hanya gambar JPG, PNG, atau WebP (tanpa GIF/video)');
      }
    } catch (_) {
      if (mounted) {
        _snack('Tidak bisa membuka galeri/kamera. Periksa izin aplikasi.');
      }
    }
  }

  // ---- Kirim -------------------------------------------------------------

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showGlassDatePicker(
      context: context,
      initialDate: _deadline ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _deadline = picked);
    }
  }

  Future<void> _submit(List<PostTag> tags) async {
    if (!_canSubmit) {
      return;
    }
    FocusScope.of(context).unfocus();
    final uploads = ref.read(uploadQueueProvider.notifier);
    if (!_isEdit && ref.read(uploadQueueProvider).post) {
      _snack('Postingan sebelumnya masih diunggah. Tunggu sebentar.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      Post? result;
      if (_isEdit) {
        result = await ref
            .read(feedControllerProvider.notifier)
            .updateCaption(widget.editing!, _caption);
      } else {
        final link = _link.text.trim();
        final questionnaire = _isQuestionnaire(tags) && link.isNotEmpty
            ? QuestionnaireInfo(
                link: link,
                deadline: _deadline,
                durationMin: int.tryParse(_minutes.text.trim()),
              )
            : null;
        final draft = PostDraft(
          caption: _caption.trim(),
          tagIds: List.of(_tagIds),
          images: List.of(_images),
          isAnonymous: _anonymous,
          lifetimeDays: _days,
          questionnaire: questionnaire,
        );
        _draftTimer?.cancel();
        // Teks tetap tersimpan di draf sampai unggahan berhasil.
        await _saveDraft();
        if (!mounted) {
          return;
        }
        // Formulir langsung ditutup; progres tampil di tombol "+" Home.
        unawaited(uploads.sendPost(draft, ScaffoldMessenger.of(context)));
      }
      if (!mounted) {
        return;
      }
      // Gambar sudah diserahkan: kosongkan agar PopScope tidak bertanya lagi.
      setState(_images.clear);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pop(result);
        }
      });
    } on PostException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _submitting = false;
        });
      }
    }
  }

  Future<void> _confirmLeave(bool didPop) async {
    if (didPop) {
      return;
    }
    final ok = await showGlassConfirm(
      context,
      title: 'Keluar tanpa memposting?',
      message: 'Gambar yang sudah kamu pilih tidak ikut tersimpan di draf.',
      confirmLabel: 'Keluar',
      destructive: true,
    );
    if (ok == true && mounted) {
      setState(_images.clear);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).maybePop();
        }
      });
    }
  }

  // ---- Tampilan ----------------------------------------------------------

  Widget _heading(String text, {bool required = false}) => Text.rich(
    TextSpan(
      text: text,
      style: HomeText.s(16, weight: FontWeight.w700),
      children: [
        if (required)
          TextSpan(
            text: '*',
            style: HomeText.s(
              16,
              weight: FontWeight.w700,
              color: HomeColors.danger.textTone,
            ),
          ),
      ],
    ),
  );

  InputDecoration _plain(String hint, {String? error}) => InputDecoration(
    hintText: hint,
    hintStyle: HomeText.s(15, color: HomeColors.faint.textTone),
    errorText: error,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    filled: false,
    isDense: true,
    contentPadding: EdgeInsets.zero,
  );

  Widget _boxed(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Color(0xFFE1E7F5).lineTone, width: 1.5),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    final tagsAsync = ref.watch(timelineTagsProvider);
    final tags = tagsAsync.asData?.value ?? const <PostTag>[];
    final canAddImage = !_isEdit && _images.length < PostRules.maxImages;

    return PopScope(
      canPop: _images.isEmpty || _isEdit,
      onPopInvokedWithResult: (didPop, _) => _confirmLeave(didPop),
      child: Scaffold(
        backgroundColor: Colors.white.surfaceTone,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Row(
                  children: [
                    const WtsBackButton(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Ubah Postingan' : 'Buat Postingan',
                        style: HomeText.s(17, weight: FontWeight.w700),
                      ),
                    ),
                    Opacity(
                      opacity: _canSubmit || _submitting ? 1 : 0.5,
                      child: Material(
                        color: HomeColors.blue.surfaceTone,
                        borderRadius: BorderRadius.circular(100),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(100),
                          onTap: _canSubmit ? () => _submit(tags) : null,
                          child: Container(
                            height: 46,
                            constraints: const BoxConstraints(minWidth: 104),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: _submitting
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white.textTone,
                                    ),
                                  )
                                : Text(
                                    _isEdit ? 'Simpan' : 'Posting',
                                    style: HomeText.s(
                                      16,
                                      weight: FontWeight.w700,
                                      color: Colors.white.textTone,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    // Penulis
                    Row(
                      children: [
                        HomeAvatar(
                          initials: _anonymous ? '?' : (user?.initials ?? '?'),
                          imagePath: _anonymous ? null : user?.avatarPath,
                          anonymous: _anonymous,
                          username: _anonymous ? null : user?.username,
                          size: 48,
                          background: Color(0xFFE3E8F7).surfaceTone,
                          foreground: HomeColors.muted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _anonymous
                                    ? 'Anonim'
                                    : '@${user?.username ?? '-'}',
                                style: HomeText.s(16, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (!_anonymous && user?.prodiName != null)
                                    user!.prodiName!,
                                  'Mahasiswa terverifikasi',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: HomeText.s(
                                  13,
                                  color: HomeColors.muted.textTone,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_restoredDraft)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                        decoration: BoxDecoration(
                          color: HomeColors.tint.surfaceTone,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            WIcon(
                              Icons.edit_note_rounded,
                              size: 20,
                              color: HomeColors.blue.textTone,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Draf terakhirmu dipulihkan',
                                style: HomeText.s(13.5),
                              ),
                            ),
                            TextButton(
                              onPressed: _discardDraft,
                              child: const Text('Buang'),
                            ),
                          ],
                        ),
                      ),
                    if (_isEdit)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          'Hanya isi postingan yang bisa diubah (dalam 24 jam pertama). '
                          'Tag, gambar, dan pilihan anonim tetap.',
                          style: HomeText.s(
                            13,
                            color: HomeColors.muted.textTone,
                            height: 1.45,
                          ),
                        ),
                      ),

                    // Anonim
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFFE6EAF5).lineTone),
                      ),
                      child: Row(
                        children: [
                          const WIcon(Icons.person_outline_rounded, size: 26),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Posting anonim',
                                  style: HomeText.s(
                                    15,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Namamu disembunyikan dari feed',
                                  style: HomeText.s(
                                    13,
                                    color: HomeColors.muted.textTone,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _anonymous,
                            onChanged: _isEdit
                                ? null
                                : (v) {
                                    setState(() => _anonymous = v);
                                    _changed();
                                  },
                            activeThumbColor: Colors.white,
                            activeTrackColor: HomeColors.blue,
                            inactiveThumbColor: Colors.white,
                            inactiveTrackColor: Color(0xFFCBD5E1).lineTone,
                            trackOutlineColor: const WidgetStatePropertyAll(
                              Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Kategori
                    _heading('Kategori', required: true),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih 1–${PostRules.maxTags} kategori.',
                      style: HomeText.s(13, color: HomeColors.muted.textTone),
                    ),
                    const SizedBox(height: 12),
                    if (tagsAsync.isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        ),
                      )
                    else if (tagsAsync.hasError)
                      TextButton(
                        onPressed: () => ref.invalidate(timelineTagsProvider),
                        child: const Text('Gagal memuat kategori. Coba lagi'),
                      )
                    else if (_isEdit)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in widget.editing!.tags)
                            PostTagChip(label: t.name),
                        ],
                      )
                    else
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final t in tags)
                            HomeChoiceChip(
                              label: t.name,
                              selected: _tagIds.contains(t.id),
                              onTap: () => _toggleTag(t),
                            ),
                        ],
                      ),
                    const SizedBox(height: 18),

                    // Judul + isi (satu kartu)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFFE6EAF5).lineTone),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _title,
                            maxLength: PostRules.titleMax,
                            maxLines: null,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            style: HomeText.s(
                              20,
                              weight: FontWeight.w700,
                              height: 1.3,
                            ),
                            decoration: _plain('Judul (opsional)'),
                            onChanged: (_) => _changed(),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _body,
                            maxLength: PostRules.captionMax,
                            minLines: 6,
                            maxLines: 14,
                            textCapitalization: TextCapitalization.sentences,
                            style: HomeText.s(
                              16,
                              color: Color(0xFF475569).textTone,
                              height: 1.5,
                            ),
                            decoration: _plain(
                              'Tulis isi postingan. Tautan boleh disertakan.',
                              error: _captionError,
                            ),
                            onChanged: (_) => _changed(),
                          ),
                        ],
                      ),
                    ),

                    // Kuesioner
                    if (!_isEdit && _isQuestionnaire(tags)) ...[
                      const SizedBox(height: 18),
                      _heading('Detail kuesioner (opsional)'),
                      const SizedBox(height: 10),
                      _boxed(
                        TextField(
                          controller: _link,
                          keyboardType: TextInputType.url,
                          style: HomeText.s(15),
                          decoration: _plain(
                            'https://forms.gle/...',
                            error: _linkError,
                          ),
                          onChanged: (_) => _changed(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickDeadline,
                              icon: const WIcon(Icons.event_outlined, size: 18),
                              label: Text(
                                _deadline == null
                                    ? 'Batas waktu'
                                    : Fmt.date(_deadline!),
                              ),
                            ),
                          ),
                          if (_deadline != null)
                            IconButton(
                              tooltip: 'Hapus batas waktu',
                              onPressed: () => setState(() => _deadline = null),
                              icon: const WIcon(Icons.close_rounded),
                            ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 140,
                            child: _boxed(
                              TextField(
                                controller: _minutes,
                                keyboardType: TextInputType.number,
                                maxLength: 3,
                                style: HomeText.s(15),
                                decoration: _plain('Menit'),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // Gambar
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _heading('Gambar'),
                        const Spacer(),
                        Text(
                          '${_images.length}/${PostRules.maxImages}',
                          style: HomeText.s(
                            13,
                            color: HomeColors.muted.textTone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 88,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (var i = 0; i < _images.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: _Thumb(
                                image: _images[i],
                                onOpen: () => showImageViewer(
                                  context,
                                  images: _images,
                                  initialIndex: i,
                                ),
                                onRemove: _isEdit
                                    ? null
                                    : () => setState(() => _images.removeAt(i)),
                              ),
                            ),
                          if (canAddImage)
                            InkWell(
                              onTap: _addImages,
                              borderRadius: BorderRadius.circular(18),
                              child: CustomPaint(
                                painter: const _DashedRRect(18),
                                child: SizedBox(
                                  width: 88,
                                  height: 88,
                                  child: WIcon(
                                    Icons.add_rounded,
                                    size: 30,
                                    color: HomeColors.blue.textTone,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'JPG, PNG, atau WebP. Tanpa GIF atau video.',
                      style: HomeText.s(13, color: HomeColors.muted.textTone),
                    ),

                    // Durasi
                    if (!_isEdit) ...[
                      const SizedBox(height: 18),
                      _heading('Hilang otomatis setelah'),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final d in PostRules.lifetimeDays)
                            HomeChoiceChip(
                              label: '$d hari',
                              selected: _days == d,
                              onTap: () {
                                setState(() => _days = d);
                                _changed();
                              },
                            ),
                        ],
                      ),
                    ],

                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Text(
                          _error!,
                          style: HomeText.s(
                            14,
                            color: HomeColors.danger.textTone,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Bilah alat di dasar (gambar + penghitung)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Material(
                  color: Colors.white.surfaceTone,
                  elevation: 0,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Color(0xFFE6EAF5).lineTone),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: canAddImage
                              ? () => _pickImages(ImageSource.gallery)
                              : null,
                          tooltip: 'Pilih dari galeri',
                          icon: WIcon(
                            Icons.image_outlined,
                            color: HomeColors.blue.textTone,
                          ),
                        ),
                        IconButton(
                          onPressed: canAddImage
                              ? () => _pickImages(ImageSource.camera)
                              : null,
                          tooltip: 'Ambil foto',
                          icon: WIcon(
                            Icons.photo_camera_outlined,
                            color: HomeColors.blue.textTone,
                          ),
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Text(
                            '${_body.text.length}/${PostRules.captionMax}',
                            style: HomeText.s(
                              14,
                              weight: FontWeight.w500,
                              color: HomeColors.muted.textTone,
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// Garis putus-putus biru untuk kotak "tambah gambar".
class _DashedRRect extends CustomPainter {
  const _DashedRRect(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7AA2F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.8),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRect old) => old.radius != radius;
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.image, required this.onRemove, this.onOpen});

  final PostImage image;
  final VoidCallback? onOpen;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: PostImageView(image: image),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: Colors.black54.surfaceTone,
                    shape: BoxShape.circle,
                  ),
                  child: WIcon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white.textTone,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
