import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_gl/flutter_gl.dart';
import 'package:image/image.dart' as img;
import 'package:three_dart/three_dart.dart' as three;

import '../../domain/entities/cabinet.dart';
import 'cabinet_picker.dart';
import 'furniture_mesh_factory.dart';
import 'scale_calibrator.dart';

/// flutter_gl + three_dart 照片融合场景控制器。
///
/// 每个 [PhotoCanvas] 实例持有一个控制器，负责 OpenGL 生命周期与渲染。
class PhotoSceneController {
  PhotoSceneController({
    required this.onRepaint,
    ScaleCalibrator? calibrator,
  }) : calibrator = calibrator ?? ScaleCalibrator();

  final VoidCallback onRepaint;
  final ScaleCalibrator calibrator;

  FlutterGlPlugin? _glPlugin;
  three.WebGLRenderer? _renderer;
  dynamic _sourceTexture;

  three.Scene? _scene;
  three.OrthographicCamera? _camera;
  three.Group? _furnitureGroup;
  three.Mesh? _backgroundPlane;

  final Map<String, three.Object3D> _cabinetObjects = {};

  double _width = 1;
  double _height = 1;
  double _dpr = 1;
  bool _disposed = false;
  bool _initialized = false;
  bool _sceneReady = false;

  String? _photoPath;
  int _photoPixelWidth = 1920;
  int _photoPixelHeight = 1080;
  bool _wireframe = false;
  String? _selectedCabinetId;
  double _selectionPulse = 0;
  bool _syncingMeshes = false;

  bool get isInitialized => _initialized;
  bool get isSceneReady => _sceneReady;
  bool get isSyncingMeshes => _syncingMeshes;
  int? get textureId => _glPlugin?.textureId;
  int get photoPixelWidth => _photoPixelWidth;
  int get photoPixelHeight => _photoPixelHeight;

  Future<void> initialize({
    required double width,
    required double height,
    required double devicePixelRatio,
  }) async {
    if (_disposed) return;

    _width = width;
    _height = height;
    _dpr = devicePixelRatio;

    _glPlugin = FlutterGlPlugin();
    await _glPlugin!.initialize(
      options: {
        'antialias': true,
        'alpha': true,
        'width': width.toInt(),
        'height': height.toInt(),
        'dpr': _dpr,
      },
    );

    _initialized = true;
    onRepaint();

    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (_disposed) return;

    await _glPlugin!.prepareContext();
    _initRenderer();
    _initBaseScene();
    _sceneReady = true;
    onRepaint();

    if (_photoPath != null) {
      await loadPhoto(_photoPath!);
    }
  }

  void _initRenderer() {
    final glPlugin = _glPlugin!;
    _renderer = three.WebGLRenderer({
      'width': _width,
      'height': _height,
      'gl': glPlugin.gl,
      'antialias': true,
      'canvas': glPlugin.element,
    });
    _renderer!.setPixelRatio(_dpr);
    _renderer!.setSize(_width, _height, false);
    _renderer!.shadowMap.enabled = false;

    if (!kIsWeb) {
      final pars = three.WebGLRenderTargetOptions({'format': three.RGBAFormat});
      final renderTarget = three.WebGLMultisampleRenderTarget(
        (_width * _dpr).toInt(),
        (_height * _dpr).toInt(),
        pars,
      );
      renderTarget.samples = 4;
      _renderer!.setRenderTarget(renderTarget);
      _sourceTexture = _renderer!.getRenderTargetGLTexture(renderTarget);
    }
  }

  void _initBaseScene() {
    _scene = three.Scene();
    _furnitureGroup = three.Group();
    _scene!.add(_furnitureGroup!);

    _scene!.add(three.AmbientLight(0xffffff, 0.75));
    final dirLight = three.DirectionalLight(0xffffff, 0.55);
    dirLight.position.set(2, 4, 5);
    _scene!.add(dirLight);

    _updateCamera();
  }

  void _updateCamera() {
    final worldW = calibrator.worldWidthForPhoto(_photoPixelWidth);
    final worldH = calibrator.worldHeightForPhoto(_photoPixelHeight);

    _camera = three.OrthographicCamera(
      -worldW / 2,
      worldW / 2,
      worldH / 2,
      -worldH / 2,
      0.01,
      100,
    );
    _camera!.position.set(0, 0, 10);
    _camera!.lookAt(three.Vector3(0, 0, 0));
  }

  Future<void> loadPhoto(String photoPath) async {
    _photoPath = photoPath;
    if (!_sceneReady || _scene == null) return;

    final bytes = await File(photoPath).readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return;

    _photoPixelWidth = decoded.width;
    _photoPixelHeight = decoded.height;

    final loader = three.TextureLoader(null);
    final texture = await loader.loadAsync(photoPath, null);
    texture.flipY = true;

    if (_backgroundPlane != null) {
      _scene!.remove(_backgroundPlane!);
      _backgroundPlane!.geometry?.dispose();
      (_backgroundPlane!.material as three.Material?)?.dispose();
    }

    _updateCamera();

    final worldW = calibrator.worldWidthForPhoto(_photoPixelWidth);
    final worldH = calibrator.worldHeightForPhoto(_photoPixelHeight);

    final geometry = three.PlaneGeometry(worldW, worldH);
    final material = three.MeshBasicMaterial({'map': texture});
    _backgroundPlane = three.Mesh(geometry, material);
    _backgroundPlane!.position.set(0, 0, -0.01);
    _scene!.add(_backgroundPlane!);

    render();
    onRepaint();
  }

  Future<void> syncCabinets(List<Cabinet> cabinets) async {
    if (!_sceneReady || _furnitureGroup == null) return;

    _syncingMeshes = true;
    onRepaint();

    try {
      final ids = cabinets.map((c) => c.id).toSet();

      for (final id in _cabinetObjects.keys.toList()) {
        if (!ids.contains(id)) {
          _removeCabinet(id);
        }
      }

      for (final cabinet in cabinets) {
        final existing = _cabinetObjects[cabinet.id];
        final dimsKey = FurnitureMeshFactory.dimensionsKey(cabinet);

        if (existing != null) {
          if (existing.userData['dimsKey'] != dimsKey) {
            _removeCabinet(cabinet.id);
            await _addCabinet(cabinet);
          } else {
            existing.position.set(
              cabinet.position.x,
              cabinet.position.y,
              cabinet.position.z,
            );
            existing.rotation.set(
              cabinet.rotation.x,
              cabinet.rotation.y,
              cabinet.rotation.z,
            );
            _alignToFloor(existing, cabinet);
          }
          continue;
        }

        await _addCabinet(cabinet);
      }

      render();
    } finally {
      _syncingMeshes = false;
      onRepaint();
    }
  }

  void setSelectedCabinetId(String? cabinetId) {
    _selectedCabinetId = cabinetId;
    _updateSelectionHighlight();
    render();
    onRepaint();
  }

  void setSelectionPulse(double value) {
    _selectionPulse = value.clamp(0.0, 1.0);
    _updateSelectionHighlight();
    render();
    onRepaint();
  }

  void _updateSelectionHighlight() {
    for (final entry in _cabinetObjects.entries) {
      _setHighlightRecursive(entry.value, entry.key == _selectedCabinetId);
    }
  }

  void _setHighlightRecursive(three.Object3D object, bool selected) {
    if (object is three.Mesh) {
      final mat = object.material as three.MeshStandardMaterial;
      mat.emissive?.setHex(selected ? 0x4488cc : 0x000000);
      mat.emissiveIntensity = selected ? 0.2 + _selectionPulse * 0.35 : 0;
      mat.needsUpdate = true;
    }
    for (final child in object.children) {
      _setHighlightRecursive(child as three.Object3D, selected);
    }
  }

  Future<void> _addCabinet(Cabinet cabinet) async {
    final object = await FurnitureMeshFactory.createMeshAsync(cabinet, wireframe: _wireframe);
    _alignToFloor(object, cabinet);
    _cabinetObjects[cabinet.id] = object;
    _furnitureGroup!.add(object);
    _updateSelectionHighlight();
  }

  void _removeCabinet(String id) {
    final object = _cabinetObjects.remove(id);
    if (object == null) return;
    _furnitureGroup!.remove(object);
    _disposeObject3D(object);
  }

  void _disposeObject3D(three.Object3D object) {
    if (object is three.Mesh) {
      object.geometry?.dispose();
      (object.material as three.Material?)?.dispose();
    }
    for (final child in object.children) {
      _disposeObject3D(child as three.Object3D);
    }
  }

  void _alignToFloor(three.Object3D object, Cabinet cabinet) {
    final worldH = calibrator.worldHeightForPhoto(_photoPixelHeight);
    final heightM = cabinet.dimensions.height / 1000;
    final floorY = -worldH / 2 + heightM / 2;
    object.position.y = floorY;
  }

  void _setWireframeRecursive(three.Object3D object, bool enabled) {
    if (object is three.Mesh) {
      final mat = object.material as three.MeshStandardMaterial;
      mat.wireframe = enabled;
      mat.opacity = enabled ? 1.0 : 0.92;
      mat.transparent = !enabled;
      mat.needsUpdate = true;
    }
    for (final child in object.children) {
      _setWireframeRecursive(child as three.Object3D, enabled);
    }
  }

  void setWireframe(bool enabled) {
    _wireframe = enabled;
    for (final object in _cabinetObjects.values) {
      _setWireframeRecursive(object, enabled);
    }
    render();
    onRepaint();
  }

  void calibrateScale({
    required double linePixelLength,
    required double realMeters,
  }) {
    calibrator.calibrate(
      linePixelLength: linePixelLength,
      realMeters: realMeters,
    );
    if (_photoPath != null) {
      unawaited(loadPhoto(_photoPath!));
    }
    render();
    onRepaint();
  }

  void transformCabinet({
    required String cabinetId,
    required double dx,
    required double dy,
    double? rotationDelta,
    double? scaleFactor,
  }) {
    final object = _cabinetObjects[cabinetId];
    if (object == null) return;

    object.position.x += dx;
    object.position.y += dy;

    if (rotationDelta != null) {
      object.rotation.y += rotationDelta;
    }

    if (scaleFactor != null && scaleFactor > 0) {
      object.scale.set(scaleFactor, scaleFactor, scaleFactor);
    }

    render();
    onRepaint();
  }

  Cabinet applyMeshTransform(Cabinet cabinet) {
    final object = _cabinetObjects[cabinet.id];
    if (object == null) return cabinet;

    return cabinet.copyWith(
      position: cabinet.position.copyWith(
        x: object.position.x,
        y: object.position.y,
        z: object.position.z,
      ),
      rotation: cabinet.rotation.copyWith(
        x: object.rotation.x,
        y: object.rotation.y,
        z: object.rotation.z,
      ),
    );
  }

  /// 将画布点击坐标转为命中的柜体 ID（正交投影 AABB）。
  String? pickCabinetAt({
    required double localX,
    required double localY,
    required List<Cabinet> cabinets,
  }) {
    if (!_sceneReady || cabinets.isEmpty) return null;

    final world = CabinetPicker.screenToWorld(
      localX: localX,
      localY: localY,
      canvasWidth: _width,
      canvasHeight: _height,
      worldWidth: calibrator.worldWidthForPhoto(_photoPixelWidth),
      worldHeight: calibrator.worldHeightForPhoto(_photoPixelHeight),
    );

    final positions = <String, ({double x, double y})>{};
    final rotationsY = <String, double>{};
    for (final entry in _cabinetObjects.entries) {
      positions[entry.key] = (x: entry.value.position.x, y: entry.value.position.y);
      rotationsY[entry.key] = entry.value.rotation.y;
    }

    return CabinetPicker.pickAt(
      worldX: world.x,
      worldY: world.y,
      cabinets: cabinets,
      positions: positions,
      rotationsY: rotationsY,
    );
  }

  /// 截取当前 3D 场景为 PNG 字节。
  Future<Uint8List?> captureScreenshot() async {
    if (!_sceneReady || _renderer == null || _glPlugin == null) return null;

    render();

    final w = (_width * _dpr).toInt();
    final h = (_height * _dpr).toInt();
    final gl = _glPlugin!.gl;

    try {
      final pixels = await gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE);
      if (pixels == null) return null;

      final pixelBytes = pixels is Uint8List ? pixels : Uint8List.fromList(pixels);
      final image = img.Image.fromBytes(
        width: w,
        height: h,
        bytes: pixelBytes.buffer,
        bytesOffset: pixelBytes.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );
      return Uint8List.fromList(img.encodePng(img.flipVertical(image)));
    } catch (_) {
      return null;
    }
  }

  void render() {
    if (!_sceneReady || _renderer == null || _camera == null || _scene == null) {
      return;
    }

    _renderer!.render(_scene!, _camera!);
    _glPlugin?.gl.flush();

    if (!kIsWeb && _sourceTexture != null) {
      _glPlugin?.updateTexture(_sourceTexture);
    }
  }

  void dispose() {
    _disposed = true;
    for (final object in _cabinetObjects.values) {
      _disposeObject3D(object);
    }
    _cabinetObjects.clear();
    _backgroundPlane?.geometry?.dispose();
    (_backgroundPlane?.material as three.Material?)?.dispose();
    _renderer?.dispose();
    _glPlugin?.dispose();
    _glPlugin = null;
    _renderer = null;
    _scene = null;
  }
}
