import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../providers/core_providers.dart';

/// Supabase Auth 会话流；未配置 Supabase 时返回 null（离线模式）。
final authSessionProvider = StreamProvider<Session?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return Stream.value(null);
  }
  return client.auth.onAuthStateChange.map((event) => event.session);
});

/// 当前用户 ID：离线模式使用 local-dev-user。
final authUserIdProvider = Provider<String>((ref) {
  if (!ref.watch(isSupabaseConfiguredProvider)) {
    return 'local-dev-user';
  }
  final session = ref.watch(authSessionProvider).valueOrNull;
  return session?.user.id ?? '';
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  if (!ref.watch(isSupabaseConfiguredProvider)) return true;
  final session = ref.watch(authSessionProvider).valueOrNull;
  return session != null;
});

/// 供 GoRouter 监听 Auth 变化。
final authRefreshListenableProvider = Provider<AuthRefreshListenable>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final listenable = AuthRefreshListenable(client?.auth.onAuthStateChange);
  ref.onDispose(listenable.dispose);
  return listenable;
});

class AuthRefreshListenable extends ChangeNotifier {
  AuthRefreshListenable(Stream<AuthState>? stream) {
    if (stream == null) return;
    _subscription = stream.listen((_) => notifyListeners());
  }

  StreamSubscription<AuthState>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
