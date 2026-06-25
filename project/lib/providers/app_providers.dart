import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/group_repository.dart';

/// Provider xác thực — dùng AuthRepository gọi API thật.
final authRepositoryProvider =
    ChangeNotifierProvider<AuthRepository>((ref) => AuthRepository());

/// Provider nhóm quỹ — nhận token từ authRepositoryProvider.
final groupRepositoryProvider =
    ChangeNotifierProvider<GroupRepository>((ref) {
  final token = ref.watch(authRepositoryProvider).token ?? '';
  return GroupRepository(token: token);
});

/// Danh sách món ăn dùng cho Vòng quay may mắn (state cục bộ, chỉnh được).
/// Bản MVP lưu trong bộ nhớ; sau này có thể đổi sang đồng bộ qua backend.
final foodOptionsProvider = StateProvider<List<String>>(
  (ref) => ['Cơm tấm', 'Phở', 'Bún bò', 'Gà rán', 'Mì cay', 'Bánh mì'],
);
