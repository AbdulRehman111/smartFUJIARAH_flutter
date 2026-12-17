// -------------------- Attachment Preview --------------------
import 'package:flutter/material.dart';
import 'package:smartfujairah/core/utils/utils.dart';
import 'package:url_launcher/url_launcher.dart';

class AttachmentPreview extends StatelessWidget {
  final String fileUrl;

  const AttachmentPreview({super.key, required this.fileUrl});

  @override
  Widget build(BuildContext context) {
    final ext = fileUrl.split('.').last.toLowerCase();
    bool isImage = ['jpg', 'jpeg', 'png', 'gif'].contains(ext);
    bool isVideo = ['mp4', 'mov', 'avi', 'mkv'].contains(ext);
    bool isAudio = ['mp3', 'wav', 'm4a'].contains(ext);

    IconData icon = Icons.insert_drive_file;
    Color color = Colors.grey.shade600;

    if (isImage) {
      icon = Icons.image;
      color = Colors.green.shade700;
    } else if (isVideo) {
      icon = Icons.videocam;
      color = Colors.red.shade400;
    } else if (isAudio) {
      icon = Icons.audiotrack;
      color = Colors.blue.shade400;
    }

    return GestureDetector(
      onTap: () {
        if (isImage) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AttachmentFullScreen(fileUrl: fileUrl),
            ),
          );
        } else {
          launchUrl(Uri.parse(getNetworkFileUrl(fileUrl)));
        }
      },
      child: Container(
        width: 60,
        height: 60,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey.shade100,
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: isImage
            ? Image.network(
                getNetworkFileUrl(fileUrl),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(icon, color: color, size: 32),
              )
            : Icon(icon, color: color, size: 32),
      ),
    );
  }
}

// -------------------- Full Screen Image --------------------
class AttachmentFullScreen extends StatelessWidget {
  final String fileUrl;
  const AttachmentFullScreen({super.key, required this.fileUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: Center(
        child: InteractiveViewer(
          child: Image.network(
            getNetworkFileUrl(fileUrl),
            errorBuilder: (_, _, _) =>
                const Icon(Icons.broken_image, color: Colors.white, size: 64),
          ),
        ),
      ),
    );
  }
}
