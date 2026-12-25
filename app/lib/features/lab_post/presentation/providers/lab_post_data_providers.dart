import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/student_value.dart';
import '../../../community/domain/entities/paged.dart';
import '../../../community/presentation/providers/community_data_providers.dart';
import '../../domain/entities/lab_post.dart';
import '../../lab_post_providers.dart';

final labPostListProvider = AsyncNotifierProvider.autoDispose
    .family<PagedNotifier<LabPost>, Paged<LabPost>?, LabPostFilter>(
      (filter) => PagedNotifier(
        (ref, page, size) => ref.read(labPostRepositoryProvider).getPosts(filter, page: page, size: size),
        idOf: (post) => post.id,
      ),
    );

final labPostProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<LabPostDetail>, LabPostDetail?, String>(
      (id) => StudentValueNotifier((ref) => ref.watch(labPostRepositoryProvider).getPost(id)),
    );
