import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/pwrzone_theme.dart';
import 'pwrzone_widgets.dart';

/// Shared dialog to attach media via direct URL or backend presign endpoint.
Future<String?> showMediaAttachDialog(
  BuildContext context, {
  String? initialUrl,
  String category = 'posts',
}) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => _MediaAttachDialog(
      initialUrl: initialUrl,
      category: category,
    ),
  );
}

class _MediaAttachDialog extends StatefulWidget {
  final String? initialUrl;
  final String category;

  const _MediaAttachDialog({
    this.initialUrl,
    required this.category,
  });

  @override
  State<_MediaAttachDialog> createState() => _MediaAttachDialogState();
}

class _MediaAttachDialogState extends State<_MediaAttachDialog> {
  late final TextEditingController _urlController;
  final _fileNameController = TextEditingController(text: 'kite_session.jpg');
  String _contentType = 'image/jpeg';
  bool _isPresigning = false;
  String? _presignError;
  String? _uploadUrl;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.initialUrl ?? '');
  }

  @override
  void dispose() {
    _urlController.dispose();
    _fileNameController.dispose();
    super.dispose();
  }

  Future<void> _requestPresign() async {
    final fileName = _fileNameController.text.trim();
    if (fileName.isEmpty) {
      setState(() => _presignError = 'Въведете име на файл.');
      return;
    }
    setState(() {
      _isPresigning = true;
      _presignError = null;
    });
    try {
      final res = await ApiService().presignMedia(
        fileName: fileName,
        contentType: _contentType,
        sizeBytes: 1024 * 800,
        category: widget.category,
      );
      if (mounted) {
        setState(() {
          _uploadUrl = res.uploadUrl;
          _urlController.text = res.publicUrl;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _presignError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isPresigning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.attach_file, color: PwrZoneColors.primaryCyan, size: 20),
          SizedBox(width: 8),
          Text('Прикачи медия'),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: 'Публичен URL на снимка / видео',
                  hintText: 'https://...',
                  prefixIcon: Icon(Icons.link),
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              const Text(
                'Или генерирай Presigned Upload URL',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: PwrZoneColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _fileNameController,
                decoration: const InputDecoration(
                  labelText: 'Име на файл',
                  prefixIcon: Icon(Icons.insert_drive_file_outlined),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _contentType,
                decoration: const InputDecoration(labelText: 'Тип файл'),
                items: const [
                  DropdownMenuItem(value: 'image/jpeg', child: Text('JPEG изображение')),
                  DropdownMenuItem(value: 'image/png', child: Text('PNG изображение')),
                  DropdownMenuItem(value: 'image/webp', child: Text('WebP изображение')),
                  DropdownMenuItem(value: 'video/mp4', child: Text('MP4 видео')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _contentType = val);
                },
              ),
              const SizedBox(height: 10),
              if (_presignError != null) ...[
                StatusBanner(message: _presignError!),
                const SizedBox(height: 8),
              ],
              if (_uploadUrl != null) ...[
                const StatusBanner(
                  message: 'Upload URL готов. Public URL е попълнен по-горе.',
                  color: PwrZoneColors.verifiedEmerald,
                  icon: Icons.check_circle_outline,
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isPresigning ? null : _requestPresign,
                  icon: _isPresigning
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text('Генерирай Presign URL'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отказ'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_urlController.text.trim()),
          child: const Text('Прикачи'),
        ),
      ],
    );
  }
}
