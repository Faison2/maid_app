import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/app_state.dart';
import '../main.dart';
import 'ui.dart';

/// The signed-in user's avatar with a camera badge. Tapping it lets them
/// take a photo, pick one from the gallery, or remove the current one.
class EditableProfilePhoto extends StatefulWidget {
  const EditableProfilePhoto({
    super.key,
    this.size = 64,
    this.border = true,
    this.showHint = false,
  });

  final double size;
  final bool border;

  /// Shows "Add photo" / "Change photo" under the picture.
  final bool showHint;

  @override
  State<EditableProfilePhoto> createState() => _EditableProfilePhotoState();
}

class _EditableProfilePhotoState extends State<EditableProfilePhoto> {
  bool _uploading = false;

  Future<void> _choose() async {
    final state = AppScope.read(context);
    final hasPhoto = state.me.hasPhoto;
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Profile photo',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'A clear, friendly photo helps employers trust you.',
                style: TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              _ActionTile(
                icon: Icons.photo_camera_rounded,
                label: 'Take a photo',
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PhotoAction.camera),
              ),
              _ActionTile(
                icon: Icons.photo_library_rounded,
                label: 'Choose from gallery',
                onTap: () =>
                    Navigator.of(sheetContext).pop(_PhotoAction.gallery),
              ),
              if (hasPhoto)
                _ActionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'Remove photo',
                  color: AppColors.error,
                  onTap: () =>
                      Navigator.of(sheetContext).pop(_PhotoAction.remove),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == null || !mounted) return;

    if (action == _PhotoAction.remove) {
      await state.removeProfilePhoto();
      if (mounted) showAppSnack(context, 'Photo removed.');
      return;
    }

    final XFile? file;
    try {
      // The picker scales and compresses on the device, so a phone photo of
      // several MB becomes a JPEG of roughly 40–120 KB.
      file = await ImagePicker().pickImage(
        source: action == _PhotoAction.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );
    } catch (e) {
      if (mounted) {
        showAppSnack(
          context,
          action == _PhotoAction.camera
              ? 'Could not open the camera. Check the app\'s camera permission.'
              : 'Could not open your photos. Check the app\'s photo permission.',
        );
      }
      return;
    }
    if (file == null || !mounted) return; // cancelled

    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      await state.uploadProfilePhoto(bytes);
      if (mounted) {
        showAppSnack(context, 'Profile photo updated.', success: true);
      }
    } on AuthException catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = AppScope.of(context).me;
    final size = widget.size;
    final badge = (size * 0.36).clamp(22.0, 34.0);

    final picture = Semantics(
      button: true,
      label: me.hasPhoto ? 'Change profile photo' : 'Add profile photo',
      child: GestureDetector(
        onTap: _uploading ? null : _choose,
        child: SizedBox(
          width: size + 4,
          height: size + 4,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AppAvatar(user: me, size: size, border: widget.border),
              if (_uploading)
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withAlpha(110),
                  ),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: size * 0.38,
                    height: size * 0.38,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    size: badge * 0.55,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!widget.showHint) return picture;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        picture,
        TextButton(
          onPressed: _uploading ? null : _choose,
          child: Text(me.hasPhoto ? 'Change photo' : 'Add photo'),
        ),
      ],
    );
  }
}

enum _PhotoAction { camera, gallery, remove }

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.textDark,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        icon,
        color: color == AppColors.textDark ? AppColors.primary : color,
      ),
      title: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      onTap: onTap,
    );
  }
}
