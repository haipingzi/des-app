import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/local/app_database.dart';
import 'data/remote/supabase_config.dart';
import 'domain/catalog/material_catalog.dart';
import 'domain/catalog/material_preset_catalog.dart';
import 'providers/core_providers.dart';
import 'services/material_preset_store.dart';
import 'services/photo_fusion/gltf_model_loader.dart';
import 'services/photo_fusion/mesh_preset_loader.dart';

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

  final appDatabase = AppDatabase();

  await MaterialCatalog.loadFromAssets();
  await MaterialPresetCatalog.loadFromAssets();
  MaterialPresetCatalog.setCustomPresets(await MaterialPresetStore(appDatabase).load());
  await MeshPresetLoader.loadKnownPresets();
  await GltfModelLoader.preloadKnownModels();
  await SupabaseConfig.initialize();

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(appDatabase),
      ],
      child: const DesApp(),
    ),
  );
}
