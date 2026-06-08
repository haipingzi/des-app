import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/local/app_database.dart';
import '../data/remote/supabase_config.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  return SupabaseConfig.clientOrNull;
});

final isSupabaseConfiguredProvider = Provider<bool>((ref) {
  return SupabaseConfig.isConfigured;
});
