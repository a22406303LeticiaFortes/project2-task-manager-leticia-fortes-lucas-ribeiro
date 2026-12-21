// ============================================================================
// services/native_service.dart — FUNCIONALIDADE NATIVA: CÂMARA E GALERIA
// Usa o plugin image_picker (como no Lab 7) para tirar uma fotografia com a
// câmara ou escolher uma imagem da galeria.
// A imagem já vem COMPRIMIDA: no máximo 1024 px e qualidade JPEG 70%
// (o enunciado pede "Image compression before upload").
// ============================================================================

import 'dart:io';

import 'package:flutter/services.dart'; // Para PlatformException
import 'package:image_picker/image_picker.dart';

import '../utils/app_exception.dart';
import '../utils/constants.dart';

class NativeService {
  final ImagePicker _picker = ImagePicker();

  // source: ImageSource.camera (câmara) ou ImageSource.gallery (galeria).
  // Devolve null se o utilizador cancelar.
  Future<File?> pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: AppConstants.maxImageSize, // Reduz o tamanho da imagem
        maxHeight: AppConstants.maxImageSize,
        imageQuality: AppConstants.imageQuality, // Comprime (0-100)
      );
      if (picked == null) return null;
      return File(picked.path);
    } on PlatformException catch (e) {
      // O utilizador recusou a permissão da câmara ou da galeria
      if (e.code == 'camera_access_denied' || e.code == 'photo_access_denied') {
        throw AppException(
          'Permission denied. Allow access in the device settings.',
        );
      }
      throw AppException(
        source == ImageSource.camera
            ? 'Could not open the camera.'
            : 'Could not open the gallery.',
      );
    }
  }
}
