import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../data/comment_repository.dart';
import '../../data/supabase_comment_repository.dart';

/// Online (Supabase). Preview/tes memakai `commentRepositoryProvider.overrideWith(...)`
/// berisi FakeCommentRepository.
final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => SupabaseCommentRepository(ref.watch(supabaseProvider)),
);
