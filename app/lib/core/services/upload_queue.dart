import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/market/domain/product.dart';
import '../../features/market/presentation/market_providers.dart';
import '../../features/timeline/data/post_draft_store.dart';
import '../../features/timeline/data/post_repository.dart';
import '../../features/timeline/domain/post.dart';
import '../../features/timeline/presentation/providers/feed_providers.dart';
import '../../features/timeline/presentation/screens/post_form_screen.dart';
import '../../shared/widgets/glass_sheet.dart';
import '../l10n/tr.dart';
import '../router/navigator_keys.dart';
import '../session/session.dart';
import '../supabase/failure.dart';

/// Status unggahan yang berjalan di latar setelah formulir ditutup.
class UploadState {
  const UploadState({
    this.post = false,
    this.product = false,
    this.postsSent = 0,
  });

  /// Postingan sedang diunggah.
  final bool post;

  /// Barang sedang diunggah.
  final bool product;

  /// Naik setiap postingan terkirim (Home menggulir ke atas).
  final int postsSent;

  UploadState copyWith({bool? post, bool? product, int? postsSent}) =>
      UploadState(
        post: post ?? this.post,
        product: product ?? this.product,
        postsSent: postsSent ?? this.postsSent,
      );
}

/// Mengunggah postingan/barang di latar (satu per jenis). Tombol "+" memantau
/// status ini untuk menampilkan lingkaran loading. Bila gagal, isian disimpan
/// di memori dan dipulihkan saat formulirnya dibuka lagi.
class UploadQueue extends Notifier<UploadState> {
  PostDraft? _failedPost;
  NewProductInput? _failedProduct;

  @override
  UploadState build() {
    // Ganti akun = isian gagal milik akun lama dibuang.
    ref.watch(currentUserIdProvider);
    _failedPost = null;
    _failedProduct = null;
    return const UploadState();
  }

  PostDraft? takeFailedPost() {
    final draft = _failedPost;
    _failedPost = null;
    return draft;
  }

  NewProductInput? takeFailedProduct() {
    final input = _failedProduct;
    _failedProduct = null;
    return input;
  }

  Future<void> sendPost(
    PostDraft draft,
    ScaffoldMessengerState messenger,
  ) async {
    if (state.post) return;
    _failedPost = null;
    state = state.copyWith(post: true);
    try {
      await ref.read(feedControllerProvider.notifier).createPost(draft);
      // Draf teks baru dihapus setelah benar-benar terkirim.
      await PostDraftStore.clear();
      if (!ref.mounted) return;
      state = state.copyWith(post: false, postsSent: state.postsSent + 1);
      _show(messenger, _tr('Postingan terkirim'));
    } catch (e) {
      if (!ref.mounted) return;
      _failedPost = draft;
      state = state.copyWith(post: false);
      _showFailure(messenger, 'Postingan gagal dikirim.', e, () {
        unawaited(
          rootNavigatorKey.currentState?.push<void>(
            MaterialPageRoute(builder: (_) => const PostFormScreen()),
          ),
        );
      });
    }
  }

  Future<void> sendProduct(
    NewProductInput input,
    ScaffoldMessengerState messenger,
  ) async {
    if (state.product) return;
    _failedProduct = null;
    state = state.copyWith(product: true);
    try {
      await ref.read(marketRepositoryProvider).createProduct(input);
      if (!ref.mounted) return;
      ref.invalidate(marketFeedProvider);
      ref.invalidate(searchFeedProvider);
      state = state.copyWith(product: false);
      _show(messenger, _tr('Barang berhasil diposting.'));
    } catch (e) {
      if (!ref.mounted) return;
      _failedProduct = input;
      state = state.copyWith(product: false);
      _showFailure(messenger, 'Barang gagal diposting.', e, () {
        final context = rootNavigatorKey.currentContext;
        if (context != null) {
          unawaited(GoRouter.of(context).push('/market/new'));
        }
      });
    }
  }

  String _tr(String id) {
    final context = rootNavigatorKey.currentContext;
    return context == null ? id : tr(context, id);
  }

  void _show(ScaffoldMessengerState messenger, String message) {
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  void _showFailure(
    ScaffoldMessengerState messenger,
    String title,
    Object error,
    VoidCallback reopen,
  ) {
    if (!messenger.mounted) return;
    final reason = switch (error) {
      PostException e => e.message,
      Failure e => e.message,
      _ => 'Terjadi kesalahan. Coba lagi.',
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        glassSnackBar(
          '${_tr(title)} ${_tr(reason)}',
          actionLabel: _tr('Buka lagi'),
          onAction: reopen,
        ),
      );
  }
}

final uploadQueueProvider = NotifierProvider<UploadQueue, UploadState>(
  UploadQueue.new,
);
