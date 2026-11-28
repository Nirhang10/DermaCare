import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/network/api_client.dart';
import '../../../../../core/theme/app_spacing.dart';

class ProductScannerScreen extends ConsumerStatefulWidget {
  const ProductScannerScreen({super.key});

  @override
  ConsumerState<ProductScannerScreen> createState() =>
      _ProductScannerScreenState();
}

class _ProductScannerScreenState extends ConsumerState<ProductScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _labelController = TextEditingController();
  XFile? _image;
  Map<String, dynamic>? _analysis;
  String? _error;
  bool _isAnalyzing = false;

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (image == null) return;
      setState(() {
        _image = image;
        _analysis = null;
        _error = null;
      });
    } catch (error) {
      setState(() => _error = 'Could not open $source. $error');
    }
  }

  Future<void> _analyze() async {
    final labelText = _labelController.text.trim();
    if (_image == null && labelText.isEmpty) {
      setState(
        () => _error =
            'Choose a product photo or enter the label/ingredient text.',
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _analysis = null;
      _error = null;
    });

    try {
      final formData = FormData();
      formData.fields.add(MapEntry('label_text', labelText));
      if (_image != null) {
        final bytes = await _image!.readAsBytes();
        formData.files.add(
          MapEntry(
            'image',
            MultipartFile.fromBytes(bytes, filename: _image!.name),
          ),
        );
      }

      final response = await ref
          .read(apiClientProvider)
          .postMultipart<Map<String, dynamic>>(
            '/products/analyze/',
            formData: formData,
          );
      if (!mounted) return;
      final data = response.data;
      if (data == null) {
        throw const FormatException('The product analysis response was empty.');
      }
      setState(() => _analysis = data);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _readableError(error));
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  String _readableError(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final nested = data['error'];
        if (nested is Map) {
          return nested['message']?.toString() ??
              'Product analysis could not be completed.';
        }
      }
    }
    return 'Product analysis failed: $error';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Skincare Product')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(
              'Capture or upload the front and ingredient label.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              height: 220,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.large),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: _image == null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.qr_code_scanner,
                            size: 54,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const Text('No product photo selected'),
                        ],
                      ),
                    )
                  : FutureBuilder<Object?>(
                      future: null,
                      builder: (context, snapshot) {
                        return _ImagePreview(image: _image!);
                      },
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Camera'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isAnalyzing
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Ingredient or label text',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _labelController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Paste or type ingredients if the photo is unclear',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: _isAnalyzing ? null : _analyze,
              icon: _isAnalyzing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isAnalyzing ? 'Analyzing...' : 'Analyze Product'),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              _MessageCard(
                icon: Icons.error_outline,
                title: 'Unable to analyze',
                message: _error!,
                color: colorScheme.error,
              ),
            ],
            if (_analysis != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _AnalysisView(analysis: _analysis!),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.image});

  final XFile image;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _buildPreview(image),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return snapshot.data!;
      },
    );
  }

  Future<Widget> _buildPreview(XFile image) async {
    final bytes = await image.readAsBytes();
    return Image.memory(
      bytes,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
    );
  }
}

class _AnalysisView extends StatelessWidget {
  const _AnalysisView({required this.analysis});

  final Map<String, dynamic> analysis;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final source = analysis['analysis_source']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: colorScheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        analysis['productName']?.toString() ??
                            'Skincare Product',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (source != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Chip(
                    label: Text(
                      source == 'openai'
                          ? 'AI analysis'
                          : 'Offline ingredient analysis',
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  analysis['verdict']?.toString() ?? '',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _DetailCard(
          title: 'Ingredients',
          icon: Icons.science_outlined,
          items: _list(analysis['ingredients']),
        ),
        _DetailCard(
          title: 'Benefits',
          icon: Icons.volunteer_activism_outlined,
          items: _list(analysis['benefits']),
        ),
        _DetailCard(
          title: 'Cautions',
          icon: Icons.warning_amber_outlined,
          items: _list(analysis['cautions']),
        ),
        _DetailCard(
          title: 'How to use',
          icon: Icons.touch_app_outlined,
          items: [
            analysis['usage']?.toString() ?? 'Follow package directions.',
          ],
        ),
        _DetailCard(
          title: 'Skin suitability',
          icon: Icons.face_retouching_natural_outlined,
          items: _suitabilityItems(analysis['suitability']),
        ),
        const SizedBox(height: AppSpacing.sm),
        _MessageCard(
          icon: Icons.medical_information_outlined,
          title: 'Disclaimer',
          message:
              analysis['disclaimer']?.toString() ??
              'Educational guidance only, not a medical diagnosis.',
          color: colorScheme.primary,
        ),
      ],
    );
  }

  List<String> _list(Object? value) {
    if (value is List) {
      return value.map((item) => item.toString()).toList();
    }
    return const [];
  }

  List<String> _suitabilityItems(Object? value) {
    if (value is! Map) return const [];
    final labels = <String>[];
    value.forEach((key, item) {
      if (item == true) {
        labels.add(_titleCase(key.toString()));
      }
    });
    return labels.isEmpty
        ? const ['Suitability could not be confirmed']
        : labels;
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.icon,
    required this.items,
  });

  final String title;
  final IconData icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• '),
                    Expanded(child: Text(item)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(message),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
