// mobile_flutter/lib/features/auth/presentation/widgets/photo_profil_picker.dart
//
// =============================================================================
// CORRECTIONS APPLIQUÉES :
//
// ERR-05 [WARNING] — unused_import 'dart:typed_data' (ligne 24)
//   FIX : Import supprimé. Uint8List n'est plus utilisé directement ici,
//         les bytes sont obtenus via XFile.readAsBytes() qui retourne un
//         Future<Uint8List> géré par ApiService.
//
// ERR-06 [WARNING] — unused_import 'package:flutter/foundation.dart' (ligne 26)
//   FIX : Import supprimé. kIsWeb n'est pas utilisé dans ce fichier.
//         La logique Web/mobile est déléguée à ApiService.uploadPhotoBytes().
//
// BUG-PHOTO-01 : Corrections déjà présentes (URL absolue + localPhotoUrl +
//                errorBuilder) — conservées telles quelles.
// =============================================================================

// import 'dart:typed_data';                         // ← ERR-05 : SUPPRIMÉ
// import 'package:flutter/foundation.dart';         // ← ERR-06 : SUPPRIMÉ

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/api_service.dart';

class PhotoProfilPicker extends StatefulWidget {
  final String userId;
  final String? currentPhotoUrl;
  final VoidCallback? onPhotoUpdated;

  const PhotoProfilPicker({
    super.key,
    required this.userId,
    this.currentPhotoUrl,
    this.onPhotoUpdated,
  });

  @override
  State<PhotoProfilPicker> createState() => _PhotoProfilPickerState();
}

class _PhotoProfilPickerState extends State<PhotoProfilPicker> {
  bool _isUploading = false;

  // BUG-PHOTO-01 FIX : URL locale pour affichage immédiat après upload
  String? _localPhotoUrl;

  @override
  void initState() {
    super.initState();
    _localPhotoUrl = widget.currentPhotoUrl;
  }

  @override
  void didUpdateWidget(PhotoProfilPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentPhotoUrl != oldWidget.currentPhotoUrl &&
        widget.currentPhotoUrl != null) {
      setState(() => _localPhotoUrl = widget.currentPhotoUrl);
    }
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _isUploading = true);

    try {
      final bytes = await picked.readAsBytes();
      final filename = picked.name.isNotEmpty ? picked.name : 'photo.jpg';

      final newUrl = await ApiService.instance.uploadPhotoBytes(
        widget.userId,
        bytes,
        filename,
      );

      final absoluteUrl = _buildAbsoluteUrl(newUrl);

      setState(() {
        _localPhotoUrl = absoluteUrl;
        _isUploading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo de profil mise à jour avec succès ✅'),
            backgroundColor: AppColors.success,
          ),
        );
        widget.onPhotoUpdated?.call();
      }
    } catch (e) {
      setState(() => _isUploading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur : ${e.toString().replaceFirst("Exception: ", "")}',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  String _buildAbsoluteUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    final domainBase = AppConstants.baseUrl.replaceFirst(
      RegExp(r'/api/?$'),
      '',
    );
    final path = url.startsWith('/') ? url : '/$url';
    return '$domainBase$path';
  }

  String? get _effectivePhotoUrl {
    final url = _localPhotoUrl ?? widget.currentPhotoUrl;
    if (url == null || url.isEmpty) return null;
    return _buildAbsoluteUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isUploading ? null : _pickAndUpload,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [_buildAvatar(), _buildCameraButton()],
      ),
    );
  }

  Widget _buildAvatar() {
    final photoUrl = _effectivePhotoUrl;

    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryContainer,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: _isUploading
            ? const Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
              )
            : photoUrl != null
            ? Image.network(
                photoUrl,
                width: 100,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildDefaultAvatar(),
                loadingBuilder: (_, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
              )
            : _buildDefaultAvatar(),
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    return Container(
      color: AppColors.primaryContainer,
      child: const Icon(
        Icons.person_rounded,
        size: 50,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildCameraButton() {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(
        Icons.camera_alt_rounded,
        color: Colors.white,
        size: 16,
      ),
    );
  }
}
