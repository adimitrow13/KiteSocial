import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';

class RegisterClubScreen extends StatefulWidget {
  final Spot spot;

  const RegisterClubScreen({super.key, required this.spot});

  @override
  State<RegisterClubScreen> createState() => _RegisterClubScreenState();
}

class _RegisterClubScreenState extends State<RegisterClubScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contactController = TextEditingController();
  String _accessMode = 'Open';
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController.text = '${widget.spot.name} Kite Club';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ApiService().createClub(
        spotId: widget.spot.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        contactInfo: _contactController.text.trim().isEmpty
            ? null
            : _contactController.text.trim(),
        accessMode: _accessMode,
      );
      await AppState().refreshClubForSpot(widget.spot.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Официалният клуб е регистриран успешно.'),
          ),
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
      appBar: AppBar(title: const Text('Регистрирай официален клуб')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: PwrCard(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VerifiedClubBadge(
                  label: 'Спот: ${widget.spot.name}',
                  color: PwrZoneColors.primaryCyan,
                  icon: Icons.place_outlined,
                ),
                const SizedBox(height: 14),
                if (_error != null) ...[
                  StatusBanner(message: _error!),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Име на клуба',
                    prefixIcon: Icon(Icons.verified_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Въведете име на клуба'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Описание на клуба и услугите',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactController,
                  decoration: const InputDecoration(
                    labelText: 'Контакти (телефон / имейл / социална мрежа)',
                    prefixIcon: Icon(Icons.contact_phone_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Режим на достъп',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: PwrZoneColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Отворен (Open)'),
                      selected: _accessMode == 'Open',
                      onSelected: (_) => setState(() => _accessMode = 'Open'),
                    ),
                    ChoiceChip(
                      label: const Text('С одобрение (Approval)'),
                      selected: _accessMode == 'ApprovalRequired',
                      onSelected: (_) =>
                          setState(() => _accessMode = 'ApprovalRequired'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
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
                        : const Text('Създай официален клуб'),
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
