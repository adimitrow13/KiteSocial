import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/apple_widgets.dart';

/// Opens the unified PwrZone v3 bottom sheet for posting or logging a 5-second session.
Future<void> showComposeSheet(
  BuildContext context, {
  bool attachSession = false,
  String? initialSpotId,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ComposeSheetContent(
      initialAttachSession: attachSession,
      initialSpotId: initialSpotId,
    ),
  );
}

/// Opens the iOS modal sheet to quote a Post, Listing, or Club Announcement into the Feed.
Future<void> showQuoteSheet(BuildContext context, PostQuote target) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _QuoteSheetContent(target: target),
  );
}

class _ComposeSheetContent extends StatefulWidget {
  final bool initialAttachSession;
  final String? initialSpotId;

  const _ComposeSheetContent({
    required this.initialAttachSession,
    this.initialSpotId,
  });

  @override
  State<_ComposeSheetContent> createState() => _ComposeSheetContentState();
}

class _ComposeSheetContentState extends State<_ComposeSheetContent> {
  final AppState _state = AppState();
  final TextEditingController _textController = TextEditingController();

  late bool _withSession;
  String? _selectedSpotId;
  int _boardIndex = 0; // 0: TwinTip, 1: Surf, 2: Foil, 3: Wing
  int _kiteSize = 9;
  int _windKnots = 24;
  int _durationMin = 90;
  bool _hasWoo = true;
  double _jumpHeight = 12.4;
  bool _shareToFeed = true;
  bool _submitting = false;

  static const List<({String label, int boardType})> _boards = [
    (label: 'TwinTip', boardType: BoardTypeInfo.twinTip),
    (label: 'Surf', boardType: BoardTypeInfo.surfboard),
    (label: 'Foil', boardType: BoardTypeInfo.hydrofoil),
    (label: 'Wing', boardType: BoardTypeInfo.wingFoil),
  ];

  static const List<int> _kiteSizes = [7, 8, 9, 10, 12, 14];
  static const List<int> _durations = [45, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    _withSession = widget.initialAttachSession;
    final spots = _state.spots;
    if (widget.initialSpotId != null &&
        spots.any((s) => s.id == widget.initialSpotId)) {
      _selectedSpotId = widget.initialSpotId;
    } else if (_state.currentUser?.homeSpotId != null &&
        spots.any((s) => s.id == _state.currentUser!.homeSpotId)) {
      _selectedSpotId = _state.currentUser!.homeSpotId;
    } else if (spots.isNotEmpty) {
      _selectedSpotId = spots.first.id;
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  List<Spot> _quickSpots() {
    final spots = _state.spots;
    final result = <Spot>[];
    void addIfMissing(Spot? sp) {
      if (sp != null &&
          result.length < 4 &&
          !result.any((existing) => existing.id == sp.id)) {
        result.add(sp);
      }
    }

    addIfMissing(spots.where((s) => s.id == _selectedSpotId).firstOrNull);
    addIfMissing(
      spots.where((s) => s.id == _state.currentUser?.homeSpotId).firstOrNull,
    );
    final byPopular = List<Spot>.from(spots)
      ..sort((a, b) => b.onWater.compareTo(a.onWater));
    for (final s in byPopular) {
      addIfMissing(s);
    }
    return result;
  }

  Future<void> _openGroupedSpotPicker() async {
    final pz = context.pz;
    final spots = _state.spots;
    final countries = <String>[];
    for (final s in spots) {
      if (!countries.contains(s.country)) countries.add(s.country);
    }

    final picked = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: pz.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Избор на спот',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: pz.text,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(_selectedSpotId),
                      child: const Text('Готово'),
                    ),
                  ],
                ),
              ),
              Divider(height: 0.5, color: pz.hairline),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (!_withSession)
                      ListTile(
                        title: Text(
                          'Без спот',
                          style: TextStyle(color: pz.textSecondary),
                        ),
                        trailing: _selectedSpotId == null
                            ? Icon(Icons.check_rounded, color: pz.accent)
                            : null,
                        onTap: () => Navigator.of(ctx).pop(''),
                      ),
                    for (final c in countries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          c.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: pz.textSecondary,
                          ),
                        ),
                      ),
                      for (final s in spots.where((x) => x.country == c))
                        ListTile(
                          dense: true,
                          title: Text(
                            s.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: pz.text,
                            ),
                          ),
                          subtitle: s.region != null
                              ? Text(
                                  s.region!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: pz.textSecondary,
                                  ),
                                )
                              : null,
                          trailing: s.id == _selectedSpotId
                              ? Icon(Icons.check_rounded, color: pz.accent)
                              : null,
                          onTap: () => Navigator.of(ctx).pop(s.id),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedSpotId = picked.isEmpty ? null : picked;
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final text = _textController.text.trim();
    if (!_withSession && text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Напиши текст или добави сесия.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      if (_withSession) {
        final targetSpot =
            _selectedSpotId ??
            (_state.spots.isNotEmpty ? _state.spots.first.id : null);
        if (targetSpot == null) {
          throw Exception('Няма избран спот.');
        }
        await _state.logSessionAndOptionalPost(
          spotId: targetSpot,
          durationMinutes: _durationMin,
          windSpeedKnots: _windKnots.toDouble(),
          kiteSize: _kiteSize.toDouble(),
          boardType: _boards[_boardIndex].boardType,
          maxJumpHeightMeters: _hasWoo ? _jumpHeight : null,
          notes: text.isNotEmpty ? text : null,
          shareToFeed: _shareToFeed,
        );
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _shareToFeed
                    ? 'Сесията и постът са публикувани.'
                    : 'Сесията е записана в профила ти.',
              ),
            ),
          );
        }
      } else {
        await _state.createPost(content: text, spotId: _selectedSpotId);
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Публикацията е добавена във Фийда.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final spots = _state.spots;
    final selectedSpot = spots.where((s) => s.id == _selectedSpotId).firstOrNull;
    final quick = _quickSpots();
    final wCol = windColor(_windKnots.toDouble(), pz.brightness);

    return Container(
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: pz.hairline, width: 0.5)),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: pz.textMuted.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Отказ',
                    style: TextStyle(color: pz.textSecondary),
                  ),
                ),
                Text(
                  _withSession ? 'Нов пост + Сесия' : 'Нов пост',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pz.text,
                  ),
                ),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pz.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _submitting ? '...' : 'Публикувай',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppleSegmentedControl(
              options: const ['Пост', 'Пост + Сесия'],
              activeIndex: _withSession ? 1 : 0,
              onChanged: (idx) => setState(() {
                _withSession = idx == 1;
                if (_withSession &&
                    _selectedSpotId == null &&
                    spots.isNotEmpty) {
                  _selectedSpotId = spots.first.id;
                }
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: _withSession
                    ? 'Кратък коментар за сесията (по желание)...'
                    : 'Сподели условия, вятър или план за каране...',
                filled: true,
                fillColor: pz.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: pz.hairline, width: 0.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: pz.hairline, width: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Compact spot selector row
            InkWell(
              onTap: _openGroupedSpotPicker,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: pz.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: pz.hairline, width: 0.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Спот',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pz.textSecondary,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          selectedSpot?.name ?? 'Без спот',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: pz.accent,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.unfold_more_rounded,
                          size: 16,
                          color: pz.accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (quick.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Бързо:',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: pz.textMuted,
                    ),
                  ),
                  for (final sp in quick)
                    ChoiceChip(
                      label: Text(sp.shortName),
                      selected: _selectedSpotId == sp.id,
                      onSelected: (_) =>
                          setState(() => _selectedSpotId = sp.id),
                      backgroundColor: pz.bg,
                      selectedColor: pz.accent,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _selectedSpotId == sp.id
                            ? Colors.white
                            : pz.textSecondary,
                      ),
                      side: BorderSide.none,
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            if (_withSession) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: pz.bg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: pz.hairline, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'БОРД',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: pz.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppleSegmentedControl(
                      options: _boards.map((b) => b.label).toList(),
                      activeIndex: _boardIndex,
                      onChanged: (idx) => setState(() => _boardIndex = idx),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Крило (m²)',
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                        Text(
                          '$_kiteSize m²',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: pz.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _kiteSizes.map((sz) {
                        final selected = _kiteSize == sz;
                        return ChoiceChip(
                          label: Text('$sz'),
                          selected: selected,
                          onSelected: (_) => setState(() => _kiteSize = sz),
                          backgroundColor: pz.card,
                          selectedColor: pz.accent,
                          labelStyle: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : pz.text,
                          ),
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Вятър',
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                        Text(
                          '$_windKnots kts',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: wCol,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 10,
                      max: 40,
                      divisions: 30,
                      value: _windKnots.toDouble(),
                      activeColor: wCol,
                      onChanged: (v) =>
                          setState(() => _windKnots = v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Времетраене',
                          style: TextStyle(
                            fontSize: 12,
                            color: pz.textSecondary,
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          children: _durations.map((dur) {
                            final selected = _durationMin == dur;
                            return ChoiceChip(
                              label: Text('$dur мин'),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _durationMin = dur),
                              backgroundColor: pz.card,
                              selectedColor: pz.accent,
                              labelStyle: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : pz.text,
                              ),
                              side: BorderSide.none,
                              visualDensity: VisualDensity.compact,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 0.5, color: pz.hairline),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Switch.adaptive(
                              value: _hasWoo,
                              activeTrackColor: pz.gold,
                              onChanged: (v) => setState(() => _hasWoo = v),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'WOO скок',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: pz.text,
                              ),
                            ),
                          ],
                        ),
                        if (_hasWoo)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => setState(() {
                                  _jumpHeight = (_jumpHeight - 0.2).clamp(
                                    1.0,
                                    35.0,
                                  );
                                }),
                                icon: Icon(
                                  Icons.remove_circle_outline,
                                  color: pz.textSecondary,
                                  size: 20,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              Text(
                                '${_jumpHeight.toStringAsFixed(1)} m',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: pz.gold,
                                ),
                              ),
                              IconButton(
                                onPressed: () => setState(() {
                                  _jumpHeight = (_jumpHeight + 0.2).clamp(
                                    1.0,
                                    35.0,
                                  );
                                }),
                                icon: Icon(
                                  Icons.add_circle_outline,
                                  color: pz.textSecondary,
                                  size: 20,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Сподели автоматично във Фийда',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: pz.textSecondary,
                          ),
                        ),
                        Switch.adaptive(
                          value: _shareToFeed,
                          activeTrackColor: pz.green,
                          onChanged: (v) => setState(() => _shareToFeed = v),
                        ),
                      ],
                    ),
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

class _QuoteSheetContent extends StatefulWidget {
  final PostQuote target;

  const _QuoteSheetContent({required this.target});

  @override
  State<_QuoteSheetContent> createState() => _QuoteSheetContentState();
}

class _QuoteSheetContentState extends State<_QuoteSheetContent> {
  final TextEditingController _controller = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await AppState().quoteToFeed(
        widget.target,
        _controller.text,
        spotId: widget.target.kind == 'announcement'
            ? widget.target.refId
            : null,
      );
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Цитатът е споделен във Фийда.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: pz.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: pz.hairline, width: 0.5)),
      ),
      padding: EdgeInsets.fromLTRB(16, 10, 16, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: pz.textMuted.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Отказ',
                    style: TextStyle(color: pz.textSecondary),
                  ),
                ),
                Text(
                  'Цитирай във Фийда',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pz.text,
                  ),
                ),
                ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: pz.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _submitting ? '...' : 'Сподели',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Добави своя коментар към цитата...',
                filled: true,
                fillColor: pz.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: pz.hairline, width: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pz.bg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: pz.hairline, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        widget.target.author,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pz.text,
                        ),
                      ),
                      if (widget.target.badgeType != 'none') ...[
                        const SizedBox(width: 5),
                        RoleBadge(badgeType: widget.target.badgeType, size: 14),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.target.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: widget.target.kind == 'listing'
                          ? pz.accent
                          : pz.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.target.meta,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: pz.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
