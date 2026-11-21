import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';

class LogSessionTab extends StatefulWidget {
  final VoidCallback? onSessionSaved;

  const LogSessionTab({super.key, this.onSessionSaved});

  @override
  State<LogSessionTab> createState() => _LogSessionTabState();
}

class _LogSessionTabState extends State<LogSessionTab> {
  final AppState _state = AppState();
  final _formKey = GlobalKey<FormState>();

  final _durationController = TextEditingController(text: '90');
  final _windController = TextEditingController(text: '20');
  final _kiteController = TextEditingController(text: '9');
  final _jumpController = TextEditingController(text: '8.5');
  final _notesController = TextEditingController();

  String? _selectedSpotId;
  DateTime _selectedDate = DateTime.now();
  int _selectedBoardType = BoardTypeInfo.twinTip;
  bool _shareToFeed = true;
  bool _isSaving = false;

  @override
  void dispose() {
    _durationController.dispose();
    _windController.dispose();
    _kiteController.dispose();
    _jumpController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveSession() async {
    if (!_formKey.currentState!.validate()) return;
    final spots = _state.spots;
    final spotId =
        _selectedSpotId ?? (spots.isNotEmpty ? spots.first.id : null);
    if (spotId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Няма налични спотове. Добавете спот първо.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _state.logSession(
        spotId: spotId,
        sessionDate: _selectedDate,
        durationMinutes: int.tryParse(_durationController.text.trim()) ?? 60,
        windSpeedKnots: double.tryParse(_windController.text.trim()) ?? 18.0,
        kiteSize: double.tryParse(_kiteController.text.trim()) ?? 9.0,
        boardType: _selectedBoardType,
        maxJumpHeightMeters: _jumpController.text.trim().isEmpty
            ? null
            : double.tryParse(_jumpController.text.trim()),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        shareToFeed: _shareToFeed,
      );
      _notesController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _shareToFeed
                  ? 'Сесията е записана и споделена във Фийда.'
                  : 'Сесията е записана успешно.',
            ),
          ),
        );
        widget.onSessionSaved?.call();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        final spots = _state.spots;
        final activeSpotId =
            (_selectedSpotId != null &&
                spots.any((s) => s.id == _selectedSpotId))
            ? _selectedSpotId
            : (spots.isNotEmpty ? spots.first.id : null);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          child: PwrCard(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.kitesurfing,
                        color: PwrZoneColors.primaryCyan,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Запиши кайт сесия',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: activeSpotId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Спот',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    items: spots
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.name} (${s.country})'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _selectedSpotId = val),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Дата на сесията',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(PwrDateUtils.shortDate(_selectedDate)),
                          const Icon(
                            Icons.edit_calendar_outlined,
                            size: 18,
                            color: PwrZoneColors.primaryCyan,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Тип дъска / екипировка',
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
                    children: BoardTypeInfo.labels.entries.map((entry) {
                      return ChoiceChip(
                        label: Text(entry.value),
                        selected: _selectedBoardType == entry.key,
                        onSelected: (_) =>
                            setState(() => _selectedBoardType = entry.key),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _durationController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Време (мин)',
                            prefixIcon: Icon(Icons.timer_outlined),
                          ),
                          validator: (v) {
                            final num = int.tryParse(v ?? '');
                            if (num == null || num < 1 || num > 1440) {
                              return '1 - 1440 мин';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _windController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Вятър (kn)',
                            prefixIcon: Icon(Icons.air),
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
                          controller: _kiteController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Крило (m2)',
                            prefixIcon: Icon(Icons.paragliding),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _jumpController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'WOO скок (m)',
                            prefixIcon: Icon(Icons.height),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Бележки за сесията',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    value: _shareToFeed,
                    contentPadding: EdgeInsets.zero,
                    activeColor: PwrZoneColors.primaryCyan,
                    title: const Text(
                      'Сподели сесията и във Фийда',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    onChanged: (val) =>
                        setState(() => _shareToFeed = val ?? false),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveSession,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: PwrZoneColors.scaffoldBg,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline),
                      label: const Text('Запази сесията'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
