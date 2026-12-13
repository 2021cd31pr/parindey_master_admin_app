import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/image_upload_helper.dart';
import '../theme/app_theme.dart';

class AdminImageInputSection extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String urlHint;
  final ValueChanged<bool>? onUploadingChanged;

  const AdminImageInputSection({
    super.key,
    required this.controller,
    this.label = 'Image URL (Optional)',
    this.urlHint = 'https://images.unsplash.com/photo...',
    this.onUploadingChanged,
  });

  @override
  State<AdminImageInputSection> createState() => _AdminImageInputSectionState();
}

class _AdminImageInputSectionState extends State<AdminImageInputSection> {
  final ApiService _apiService = ApiService();

  // 0 = Camera / Gallery, 1 = Image URL
  late int _mode;
  Uint8List? _pickedBytes;
  bool _isProcessing = false;
  String? _optimizationSummary;

  @override
  void initState() {
    super.initState();
    _mode = widget.controller.text.trim().isNotEmpty ? 1 : 0;
  }

  void _setUploading(bool val) {
    if (!mounted) return;
    setState(() => _isProcessing = val);
    widget.onUploadingChanged?.call(val);
  }

  Future<void> _pickOptimizeAndUpload(ImageSource source) async {
    if (_isProcessing) return;
    _setUploading(true);
    try {
      final optimized = await ImageUploadHelper.pickAndOptimize(source);
      if (!mounted || optimized == null) return;

      final uploadedUrl = await _apiService.uploadImage(optimized.bytes);

      if (mounted) {
        setState(() {
          _pickedBytes = optimized.bytes;
          _optimizationSummary = optimized.summaryText;
          widget.controller.text = uploadedUrl;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${optimized.summaryText} • Uploaded!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image upload failed: $e'),
            backgroundColor: AppTheme.errorText,
          ),
        );
      }
    } finally {
      _setUploading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUrl = widget.controller.text.trim();
    final hasPreview = _pickedBytes != null || currentUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 8),

        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _isProcessing ? null : () => setState(() => _mode = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _mode == 0 ? AppTheme.primaryAccent : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: _mode == 0 ? Colors.white : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Camera / Gallery',
                          style: TextStyle(
                            color: _mode == 0 ? Colors.white : AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: _isProcessing ? null : () => setState(() => _mode = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: _mode == 1 ? AppTheme.primaryAccent : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.link_rounded,
                          size: 16,
                          color: _mode == 1 ? Colors.white : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Image URL',
                          style: TextStyle(
                            color: _mode == 1 ? Colors.white : AppTheme.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        if (_mode == 0) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryAccent,
                    side: const BorderSide(color: AppTheme.primaryAccent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: const Text('Camera', style: TextStyle(fontSize: 12.5)),
                  onPressed: _isProcessing ? null : () => _pickOptimizeAndUpload(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    side: const BorderSide(color: AppTheme.borderLight),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Gallery', style: TextStyle(fontSize: 12.5)),
                  onPressed: _isProcessing ? null : () => _pickOptimizeAndUpload(ImageSource.gallery),
                ),
              ),
            ],
          ),
          if (currentUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Uploaded: $currentUrl',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
        ] else ...[
          TextFormField(
            controller: widget.controller,
            onChanged: (_) => setState(() {
              _pickedBytes = null;
              _optimizationSummary = null;
            }),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: widget.urlHint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
            validator: (v) {
              if (v != null && v.trim().isNotEmpty) {
                final url = v.trim();
                if (!url.startsWith('http://') && !url.startsWith('https://')) {
                  return 'URL must start with http:// or https://';
                }
              }
              return null;
            },
          ),
        ],

        if (_optimizationSummary != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withValues(alpha: 0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.compress_rounded, size: 14, color: Colors.green),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _optimizationSummary!,
                    style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],

        if (_isProcessing) ...[
          const SizedBox(height: 8),
          Container(
            height: 100,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppTheme.primaryAccent, strokeWidth: 2.5),
                  SizedBox(height: 8),
                  Text('Optimizing & uploading image...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                ],
              ),
            ),
          ),
        ] else if (hasPreview) ...[
          const SizedBox(height: 8),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: _pickedBytes != null
                    ? Image.memory(_pickedBytes!, height: 120, width: double.infinity, fit: BoxFit.cover)
                    : Image.network(
                        currentUrl,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => Container(
                          height: 60,
                          color: AppTheme.surfaceElevated,
                          alignment: Alignment.center,
                          child: const Text('Image preview unavailable', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        ),
                      ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  radius: 14,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.close, size: 15, color: Colors.white),
                    onPressed: () {
                      setState(() {
                      _pickedBytes = null;
                        _optimizationSummary = null;
                        widget.controller.clear();
                      });
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
