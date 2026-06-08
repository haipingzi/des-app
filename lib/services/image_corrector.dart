import 'dart:io';

/// 照片透视校正服务（P1 阶段接入 OpenCV / pro_image_editor）。
class ImagePerspectiveCorrector {
  static Future<File> correct(File inputImage) async {
    // MVP: 直接返回原图，后续实现边缘检测 + 透视变换
    return inputImage;
  }
}
