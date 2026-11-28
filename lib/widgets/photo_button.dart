import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:whats_in_store_app/main.dart';
import 'package:whats_in_store_app/pages/camera_page.dart';

/// Camera button that shows a check once a photo is taken.
class PhotoButton extends StatelessWidget {
  final XFile? image;
  final ValueChanged<XFile?> onChanged;

  const PhotoButton({required this.image, required this.onChanged, super.key});

  Future<void> _takePhoto(BuildContext context) async {
    if (globalCameras.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No camera available')));
      return;
    }
    final file = await Navigator.push<XFile>(
      context,
      MaterialPageRoute(builder: (_) => CameraPage(cameras: globalCameras)),
    );
    if (file != null) onChanged(file);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ElevatedButton(
          key: const ValueKey('camera'),
          style: ElevatedButton.styleFrom(minimumSize: const Size(70, 70)),
          onPressed: () => _takePhoto(context),
          child: Icon(
            image == null ? Icons.camera_alt_rounded : Icons.check,
            size: 40,
          ),
        ),
        if (image != null)
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.transparent,
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
            onPressed: () => onChanged(null),
            child: const Text('Photo added · remove'),
          ),
      ],
    );
  }
}
