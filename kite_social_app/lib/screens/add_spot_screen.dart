import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';

class AddSpotScreen extends StatefulWidget {
  const AddSpotScreen({super.key});

  @override
  State<AddSpotScreen> createState() => _AddSpotScreenState();
}

class _AddSpotScreenState extends State<AddSpotScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _regionController = TextEditingController();
  final _windController = TextEditingController(text: 'N, NE, E');
  final _latController = TextEditingController(text: '42.4167');
  final _lngController = TextEditingController(text: '27.6486');
  final _descriptionController = TextEditingController();
  final _imageController = TextEditingController();

  String _country = 'България';
  int _waterType = WaterTypeInfo.flat;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _regionController.dispose();
    _windController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _descriptionController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await AppState().createSpot(
        name: _nameController.text.trim(),
        country: _country,
        region: _regionController.text.trim().isEmpty
            ? null
            : _regionController.text.trim(),
        latitude: double.tryParse(_latController.text.trim()) ?? 42.4167,
        longitude: double.tryParse(_lngController.text.trim()) ?? 27.6486,
        waterType: _waterType,
        bestWindDirections: _windController.text.trim(),
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        imageUrl: _imageController.text.trim().isEmpty
            ? null
            : _imageController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Спотът е добавен успешно.')),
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
      appBar: AppBar(title: const Text('Добави нов спот')),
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
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Име на спота',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Въведете име на спота'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _country,
                  decoration: const InputDecoration(
                    labelText: 'Държава',
                    prefixIcon: Icon(Icons.public),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'България', child: Text('България')),
                    DropdownMenuItem(value: 'Гърция', child: Text('Гърция')),
                    DropdownMenuItem(value: 'Турция', child: Text('Турция')),
                    DropdownMenuItem(value: 'Румъния', child: Text('Румъния')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _country = val);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _regionController,
                  decoration: const InputDecoration(
                    labelText: 'Регион / Област',
                    prefixIcon: Icon(Icons.map_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Тип вода',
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
                  children: WaterTypeInfo.labels.entries.map((entry) {
                    return ChoiceChip(
                      label: Text(entry.value),
                      selected: _waterType == entry.key,
                      onSelected: (_) => setState(() => _waterType = entry.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _windController,
                  decoration: const InputDecoration(
                    labelText: 'Подходящи посоки на вятъра',
                    prefixIcon: Icon(Icons.air),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Посочете посока на вятъра'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _latController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Ширина (Lat)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _lngController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Дължина (Lng)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Описание и особености',
                    prefixIcon: Icon(Icons.info_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageController,
                  decoration: const InputDecoration(
                    labelText: 'URL на снимка (по избор)',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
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
                        : const Text('Създай спот'),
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
