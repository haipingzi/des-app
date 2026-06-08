import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/remote/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // 开发环境允许无 .env 文件运行（纯离线模式）
  }

  await SupabaseConfig.initialize();

  runApp(const ProviderScope(child: DesApp()));
}
