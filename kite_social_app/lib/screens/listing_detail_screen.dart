import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
import '../widgets/compose_sheet.dart';
import '../widgets/pwrzone_widgets.dart';
import 'public_profile_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final MarketplaceListing listing;

  const ListingDetailScreen({super.key, required this.listing});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  final AppState _state = AppState();
  final _inquiryController = TextEditingController();
  late MarketplaceListing _listing;
  bool _isSendingInquiry = false;
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _listing = widget.listing;
    _refreshDetail();
  }

  @override
  void dispose() {
    _inquiryController.dispose();
    super.dispose();
  }

  Future<void> _refreshDetail() async {
    try {
      final fresh = await ApiService().getListing(_listing.id);
      if (mounted) setState(() => _listing = fresh);
    } catch (_) {}
  }

  Future<void> _sendInquiry() async {
    final text = _inquiryController.text.trim();
    if (text.isEmpty || _isSendingInquiry) return;
    setState(() => _isSendingInquiry = true);
    try {
      await ApiService().sendListingInquiry(_listing.id, text);
      _inquiryController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Запитването е изпратено до продавача.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingInquiry = false);
    }
  }

  Future<void> _toggleSold() async {
    setState(() => _isMutating = true);
    try {
      await _state.toggleListingSold(_listing.id);
      if (mounted) {
        setState(() => _listing.isSold = !_listing.isSold);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _deleteListing() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Изтриване на обява'),
        content: const Text('Сигурни ли сте, че искате да изтриете обявата?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Отказ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: PwrZoneColors.errorRose,
              foregroundColor: PwrZoneColors.textPrimary,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Изтрий'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _isMutating = true);
    try {
      await _state.deleteListing(_listing.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _isMutating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final isOwner = _state.currentUser?.id == _listing.sellerId;

    return Scaffold(
      backgroundColor: pz.bg,
      appBar: AppBar(
        backgroundColor: pz.glassBg,
        title: const Text('Детайли за обявата'),
        actions: [
          IconButton(
            tooltip: 'Запази',
            icon: Icon(
              _listing.isSavedByCurrentUser
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color: _listing.isSavedByCurrentUser
                  ? pz.gold
                  : pz.textSecondary,
            ),
            onPressed: () async {
              await _state.toggleSaveListing(_listing.id);
              if (mounted) {
                setState(() {
                  _listing.isSavedByCurrentUser =
                      !_listing.isSavedByCurrentUser;
                });
              }
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: pz.hairline),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_listing.primaryImageUrl != null) ...[
            PwrMediaPreview(url: _listing.primaryImageUrl!, height: 220),
            const SizedBox(height: 14),
          ],
          PwrCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_listing.isSold) ...[
                  VerifiedClubBadge(
                    label: 'ПРОДАДЕНО',
                    color: pz.red,
                    icon: Icons.sell_outlined,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  _listing.title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: pz.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${WindMath.formatEur(_listing.displayPriceEur)} €',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: pz.accent,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => showQuoteSheet(
                      context,
                      PostQuote(
                        kind: 'listing',
                        refId: _listing.id,
                        author: 'Пазар · ${_listing.sellerName}',
                        badgeType: 'none',
                        title: _listing.title,
                        meta:
                            '${WindMath.formatEur(_listing.displayPriceEur)} € · ${_listing.size ?? _listing.category} · ${_listing.location}',
                      ),
                    ),
                    icon: Icon(
                      Icons.format_quote_rounded,
                      size: 18,
                      color: pz.accent,
                    ),
                    label: const Text('Цитирай във Фийда'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Seller Card
          PwrCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PublicProfileScreen(userId: _listing.sellerId),
              ),
            ),
            child: Row(
              children: [
                UserAvatar(
                  avatarUrl: _listing.sellerAvatarUrl,
                  fallbackName: _listing.sellerName,
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _listing.sellerName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: pz.text,
                        ),
                      ),
                      if (_listing.sellerClubName != null) ...[
                        const SizedBox(height: 4),
                        VerifiedClubBadge(
                          label: _listing.sellerClubName!,
                          color: pz.green,
                          icon: Icons.verified,
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: pz.textMuted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Specs Grid
          PwrCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Спецификации',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: pz.text,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _specBox(context, 'Категория', _listing.category),
                    _specBox(context, 'Състояние', _listing.condition),
                    if (_listing.year != null)
                      _specBox(context, 'Година', '${_listing.year}'),
                    if (_listing.size != null && _listing.size!.isNotEmpty)
                      _specBox(context, 'Размер', _listing.size!),
                    _specBox(context, 'Локация', _listing.location),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 0.5, color: pz.hairline),
                const SizedBox(height: 10),
                Text(
                  'Описание',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: pz.text,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _listing.description,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: pz.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (isOwner)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isMutating ? null : _toggleSold,
                    icon: Icon(
                      _listing.isSold ? Icons.undo : Icons.check_circle_outline,
                    ),
                    label: Text(
                      _listing.isSold
                          ? 'Върни в продажба'
                          : 'Маркирай като продадено',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pz.red,
                    side: BorderSide(color: pz.red),
                  ),
                  onPressed: _isMutating ? null : _deleteListing,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Изтрий'),
                ),
              ],
            )
          else
            PwrCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Изпрати запитване до продавача',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: pz.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _inquiryController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText:
                          'Здравей, налично ли е все още и може ли оглед?',
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: _isSendingInquiry ? null : _sendInquiry,
                    icon: const Icon(Icons.send, size: 17),
                    label: const Text('Изпрати запитване'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _specBox(BuildContext context, String label, String value) {
    final pz = context.pz;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: pz.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pz.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: pz.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: pz.text,
            ),
          ),
        ],
      ),
    );
  }
}
