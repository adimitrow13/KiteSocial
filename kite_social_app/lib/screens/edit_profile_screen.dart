import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/media_attach_dialog.dart';
import '../widgets/pwrzone_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _bioController;
  late final TextEditingController _avatarController;
  late int _skillLevel;
  String? _homeSpotId;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = AppState().currentUser;
    _fullNameController = TextEditingController(text: user?.fullName ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    _avatarController = TextEditingController(text: user?.avatarUrl ?? '');
    _skillLevel = user?.skillLevel ?? SkillLevelInfo.beginner;
    _homeSpotId = user?.homeSpotId;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await AppState().updateProfile(
        fullName: _fullNameController.text.trim(),
        bio: _bioController.text.trim(),
        skillLevel: _skillLevel,
        homeSpotId: _homeSpotId,
        avatarUrl: _avatarController.text.trim().isEmpty
            ? null
            : _avatarController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Профилът е обновен успешно.')),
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
    final spots = AppState().spots;
    final hasMatchingHomeSpot =
        _homeSpotId != null && spots.any((s) => s.id == _homeSpotId);

    return Scaffold(
      appBar: AppBar(title: const Text('Редактирай профила')),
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
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Име и фамилия',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Името е задължително'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bioController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Био / Стил на каране',
                    prefixIcon: Icon(Icons.edit_note),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _avatarController,
                        decoration: const InputDecoration(
                          labelText: 'Аватар URL (по избор)',
                          prefixIcon: Icon(Icons.image_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Presign качване',
                      style: IconButton.styleFrom(
                        backgroundColor: PwrZoneColors.surfaceElevated,
                      ),
                      onPressed: () async {
                        final url = await showMediaAttachDialog(
                          context,
                          initialUrl: _avatarController.text.trim(),
                          category: 'avatars',
                        );
                        if (url != null && url.isNotEmpty) {
                          setState(() => _avatarController.text = url);
                        }
                      },
                      icon: const Icon(
                        Icons.cloud_upload_outlined,
                        color: PwrZoneColors.primaryCyan,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ниво на каране',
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
                  children: SkillLevelInfo.labels.entries.map((entry) {
                    return ChoiceChip(
                      label: Text(entry.value),
                      selected: _skillLevel == entry.key,
                      onSelected: (_) => setState(() => _skillLevel = entry.key),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String?>(
                  initialValue: hasMatchingHomeSpot ? _homeSpotId : null,
                  decoration: const InputDecoration(
                    labelText: 'Домашен спот',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Без избран спот'),
                    ),
                    ...spots.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text('${s.name} (${s.country})'),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _homeSpotId = val),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: PwrZoneColors.scaffoldBg,
                            ),
                          )
                        : const Text('Запази промените'),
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
