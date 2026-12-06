import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/media_attach_dialog.dart';
import '../widgets/pwrzone_widgets.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _yearController = TextEditingController(text: '2024');
  final _sizeController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageController = TextEditingController();

  static const List<String> _categories = [
    'Крила',
    'Бордове',
    'Барове',
    'Трапци',
    'Неопрени',
    'Foil / Wing',
  ];

  static const List<String> _conditions = [
    'Ново',
    'Като ново',
    'Добро',
    'За ремонт',
  ];

  String _category = _categories.first;
  String _condition = 'Като ново';
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _yearController.dispose();
    _sizeController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  double get _computedEur {
    final bgn = double.tryParse(_priceController.text.trim()) ?? 0.0;
    return bgn / 1.95583;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final imageUrl = _imageController.text.trim();
      await AppState().createListing(
        title: _titleController.text.trim(),
        category: _category,
        condition: _condition,
        priceBgn: double.parse(_priceController.text.trim()),
        year: int.tryParse(_yearController.text.trim()),
        size: _sizeController.text.trim().isEmpty
            ? null
            : _sizeController.text.trim(),
        location: _locationController.text.trim(),
        description: _descriptionController.text.trim(),
        imageUrls: imageUrl.isEmpty ? null : [imageUrl],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Обявата е публикувана успешно.')),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Нова обява в Пазара')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: PwrCard(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  StatusBanner(message: _error!),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Заглавие (напр. Duotone Rebel 9m)',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Въведете заглавие'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Категория',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Състояние',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PwrZoneColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _conditions.map((cond) {
                    return ChoiceChip(
                      label: Text(cond),
                      selected: _condition == cond,
                      onSelected: (_) => setState(() => _condition = cond),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        onChanged: (_) => setState(() {}),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Цена (лв. / BGN)',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                        validator: (v) {
                          final val = double.tryParse(v ?? '');
                          if (val == null || val <= 0) {
                            return 'Въведете валидна цена';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: context.pz.elevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: context.pz.hairline,
                          width: 0.5,
                        ),
                      ),
                      child: Text(
                        '${_computedEur.toStringAsFixed(0)} €',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: context.pz.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _yearController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Година',
                          prefixIcon: Icon(Icons.calendar_today_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _sizeController,
                        decoration: const InputDecoration(
                          labelText: 'Размер',
                          prefixIcon: Icon(Icons.straighten),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Локация (напр. Бургас / София)',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Въведете локация'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Описание на състоянието и комплекта',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Въведете описание'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _imageController,
                        decoration: const InputDecoration(
                          labelText: 'URL на снимка (по избор)',
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: PwrZoneColors.surfaceElevated,
                      ),
                      onPressed: () async {
                        final url = await showMediaAttachDialog(
                          context,
                          initialUrl: _imageController.text.trim(),
                          category: 'listings',
                        );
                        if (url != null && url.isNotEmpty) {
                          setState(() => _imageController.text = url);
                        }
                      },
                      icon: const Icon(
                        Icons.cloud_upload_outlined,
                        color: PwrZoneColors.primaryCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: PwrZoneColors.scaffoldBg,
                            ),
                          )
                        : const Text('Публикувай обява'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
