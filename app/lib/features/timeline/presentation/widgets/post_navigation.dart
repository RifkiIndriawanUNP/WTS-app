import 'package:flutter/material.dart';

import '../../domain/post.dart';
import '../screens/post_search_screen.dart';

/// Ketuk tag pada postingan: buka halaman pencarian pada tab Postingan dengan
/// kategori itu sebagai filter dan kolom pencarian kosong.
void openTagSearch(BuildContext context, PostTag tag) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => PostSearchScreen(initialTagId: tag.id)),
  );
}
