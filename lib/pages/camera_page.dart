import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:whats_in_store_app/pages/home_page.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({required this.cameras, super.key});

  final List<CameraDescription> cameras;

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late CameraController controller;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    controller = CameraController(widget.cameras[0], ResolutionPreset.max);
    controller
        .initialize()
        .then((_) {
          if (!mounted) {
            return;
          }
          setState(() {});
        })
        .catchError((Object e) {
          if (e is CameraException) {
            switch (e.code) {
              case 'CameraAccessDenied':
                errorMessage = 'Camera Access Denied';
                break;
              default:
                StateError('Error with camera access: $e');
                break;
            }
          }
        });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<XFile?> takePicture() async {
    if (controller.value.isTakingPicture) {
      return null;
    }

    try {
      final XFile file = await controller.takePicture();
      return file;
    } on CameraException catch (e) {
      errorMessage = e.description;
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Page'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (context) => const HomePage()));
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          takePicture().then((XFile? file) {
            if (mounted && file != null) {
              setState(() {
                Navigator.pop(context, file);
              });
            }
          });
        },
        child: const Icon(Icons.camera),
      ),
      body: Column(children: [Expanded(child: CameraPreview(controller))]),
    );
  }
}
