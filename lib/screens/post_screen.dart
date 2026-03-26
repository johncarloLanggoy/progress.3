import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/app_state.dart';
import '../utils/colors.dart';

class PostScreen extends StatefulWidget {
  final VoidCallback onPosted;
  const PostScreen({super.key, required this.onPosted});

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  final _captionCtrl = TextEditingController();
  String _game = 'Valorant';
  bool _posted = false;
  bool _loading = false;

  // Media picking
  XFile? _selectedMedia;
  bool _isVideo = false;
  String? _previewUrl;
  Uint8List? _webImageBytes;

  final ImagePicker _picker = ImagePicker();

  final _games = const [
    {'name': 'Valorant', 'color': BK.val, 'icon': FontAwesomeIcons.crosshairs},
    {'name': 'Roblox', 'color': BK.rblx, 'icon': FontAwesomeIcons.cube},
    {'name': 'Minecraft', 'color': BK.mc, 'icon': FontAwesomeIcons.cubes},
    {'name': 'Crossfire', 'color': BK.cf, 'icon': FontAwesomeIcons.fire},
    {'name': 'LoL', 'color': BK.lol, 'icon': FontAwesomeIcons.shieldHalved},
  ];

  Color get _gameColor =>
      _games.firstWhere((g) => g['name'] == _game)['color'] as Color;

  // Convert image to base64 with compression
  Future<String?> _convertImageToBase64() async {
    if (_selectedMedia == null) return null;

    try {
      final bytes = await _selectedMedia!.readAsBytes();
      final sizeInKB = bytes.length / 1024;

      print('Original image size: ${sizeInKB.toStringAsFixed(1)} KB');

      // Check size - Firestore has 1MB limit for documents
      // Base64 increases size by ~33%, so we limit to 500KB original
      if (sizeInKB > 500) {
        _showError('Image too large (${sizeInKB.toStringAsFixed(1)}KB). Max 500KB.');
        return null;
      }

      // Get image type
      final extension = _selectedMedia!.path.split('.').last.toLowerCase();
      final mimeType = extension == 'png' ? 'image/png' : 'image/jpeg';

      // Convert to base64
      final base64String = base64Encode(bytes);
      final result = 'data:$mimeType;base64,$base64String';

      print('Base64 size: ${(result.length / 1024).toStringAsFixed(1)} KB');

      return result;
    } catch (e) {
      print('Base64 conversion error: $e');
      _showError('Failed to process image: $e');
      return null;
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 70, // Compress image
      );

      if (image != null) {
        setState(() {
          _selectedMedia = image;
          _isVideo = false;
        });

        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
          setState(() {
            _previewUrl = dataUrl;
            _webImageBytes = bytes;
          });
        } else {
          setState(() {
            _previewUrl = image.path;
          });
        }
      }
    } catch (e) {
      print('Pick image error: $e');
      _showError('Failed to pick image');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
      );

      if (video != null) {
        final fileSize = await video.length();
        final sizeInMB = fileSize / (1024 * 1024);

        if (sizeInMB > 50) {
          _showError('Video too large (${sizeInMB.toStringAsFixed(1)}MB). Max 50MB.');
          return;
        }

        setState(() {
          _selectedMedia = video;
          _isVideo = true;
          _previewUrl = video.path;
        });

        if (kIsWeb) {
          final bytes = await video.readAsBytes();
          final dataUrl = 'data:video/mp4;base64,${base64Encode(bytes)}';
          setState(() {
            _previewUrl = dataUrl;
          });
        }
      }
    } catch (e) {
      print('Pick video error: $e');
      _showError('Failed to pick video');
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 70,
      );

      if (photo != null) {
        setState(() {
          _selectedMedia = photo;
          _isVideo = false;
        });

        if (kIsWeb) {
          final bytes = await photo.readAsBytes();
          final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
          setState(() {
            _previewUrl = dataUrl;
            _webImageBytes = bytes;
          });
        } else {
          setState(() {
            _previewUrl = photo.path;
          });
        }
      }
    } catch (e) {
      print('Take photo error: $e');
      _showError('Failed to take photo');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: BK.card,
        content: Text(message, style: TextStyle(color: BK.error)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showMediaPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: BK.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.photo_library, color: BK.accent),
              title: Text('Choose from Gallery', style: TextStyle(color: BK.text)),
              subtitle: Text('Images auto-compressed', style: TextStyle(color: BK.sub, fontSize: 11)),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage();
              },
            ),
            ListTile(
              leading: Icon(Icons.video_library, color: BK.accent),
              title: Text('Choose Video', style: TextStyle(color: BK.text)),
              subtitle: Text('Up to 50MB', style: TextStyle(color: BK.sub, fontSize: 11)),
              onTap: () {
                Navigator.pop(ctx);
                _pickVideo();
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: BK.accent),
              title: Text('Take a Photo', style: TextStyle(color: BK.text)),
              subtitle: Text('Use camera', style: TextStyle(color: BK.sub, fontSize: 11)),
              onTap: () {
                Navigator.pop(ctx);
                _takePhoto();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _removeMedia() {
    setState(() {
      _selectedMedia = null;
      _isVideo = false;
      _previewUrl = null;
      _webImageBytes = null;
    });
  }

  void _post() async {
    final text = _captionCtrl.text.trim();
    if (text.isEmpty) {
      _showError('Please enter a caption');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      String? base64Image;

      // Convert image to base64 if selected
      if (_selectedMedia != null && !_isVideo) {
        base64Image = await _convertImageToBase64();
        if (base64Image == null && _selectedMedia != null) {
          // Failed to convert or image too large
          setState(() {
            _loading = false;
          });
          return;
        }
      } else if (_isVideo) {
        _showError('Video upload is not supported yet. Please use images only.');
        setState(() {
          _loading = false;
        });
        return;
      }

      // Create post with base64 image
      await AppState.createPostWithBase64(
        game: _game,
        content: text,
        base64Image: base64Image,
      );

      // Success!
      setState(() {
        _posted = true;
        _loading = false;
        _captionCtrl.clear();
        _selectedMedia = null;
        _isVideo = false;
        _previewUrl = null;
        _webImageBytes = null;
      });

      widget.onPosted();

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: BK.card,
        content: Row(children: [
          const Icon(Icons.check_circle, color: BK.success),
          const SizedBox(width: 10),
          Text('Posted to #$_game! 🎮', style: TextStyle(color: BK.text)),
        ]),
        duration: const Duration(seconds: 2),
      ));

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() => _posted = false);
        }
      });

    } catch (e) {
      setState(() {
        _loading = false;
      });
      _showError('Failed to post: ${e.toString()}');
    }
  }

  Widget _buildMediaPreview() {
    if (_previewUrl == null) {
      return Container(
        color: BK.surface,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.photo_library,
                color: BK.sub,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                'Tap to add photo',
                style: TextStyle(color: BK.text, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                'Images up to 500KB (auto-compressed)',
                style: TextStyle(color: BK.sub, fontSize: 11),
              ),
            ],
          ),
        ),
      );
    }

    if (_isVideo) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.play_circle_filled, size: 64, color: BK.accent),
            const SizedBox(height: 12),
            Text(
              'Video ready to upload',
              style: TextStyle(color: BK.text, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Image preview
    if (kIsWeb) {
      return Image.network(
        _previewUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 50),
      );
    } else {
      return Image.file(
        File(_previewUrl!),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 50),
      );
    }
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = AppState.currentUser!;

    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        elevation: 0,
        title: Text(
          'Create Post',
          style: TextStyle(color: BK.text, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: GestureDetector(
              onTap: _loading ? null : _post,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BK.accent, BK.pink],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: _loading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text(
                  'Post',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_gameColor.withOpacity(0.8), _gameColor.withOpacity(0.3)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.person, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.username, style: TextStyle(color: BK.text, fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(user.handle, style: TextStyle(color: BK.sub, fontSize: 12)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _captionCtrl,
              maxLines: 5,
              style: TextStyle(color: BK.text, fontSize: 16, height: 1.4),
              decoration: InputDecoration(
                hintText: "What's your highlight? 😍💕",
                hintStyle: TextStyle(color: BK.sub, fontSize: 15),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
            const SizedBox(height: 16),

            GestureDetector(
              onTap: _loading ? null : _showMediaPicker,
              child: Container(
                height: (_previewUrl != null) ? 250 : 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: BK.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _gameColor.withOpacity(0.3)),
                ),
                child: (_previewUrl != null)
                    ? Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: _buildMediaPreview(),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: _removeMedia,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo_library, size: 40, color: _gameColor.withOpacity(0.6)),
                    const SizedBox(height: 12),
                    Text(
                      'Add photo',
                      style: TextStyle(color: _gameColor.withOpacity(0.9), fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap to select photo (max 500KB)',
                      style: TextStyle(color: BK.sub, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text('Tag your game', style: TextStyle(color: BK.text, fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _games.map((g) {
                final isSelected = _game == g['name'];
                final color = g['color'] as Color;
                return GestureDetector(
                  onTap: _loading ? null : () => setState(() => _game = g['name'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.2) : BK.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? color : BK.border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(g['icon'] as IconData, color: isSelected ? color : BK.sub, size: 14),
                        const SizedBox(width: 8),
                        Text(g['name'] as String, style: TextStyle(color: isSelected ? color : BK.sub, fontSize: 13)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            if (_posted) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BK.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: BK.success.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: BK.success),
                    const SizedBox(width: 12),
                    Text('Your highlight is live! 🎉', style: TextStyle(color: BK.text, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}