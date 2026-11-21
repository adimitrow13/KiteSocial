import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'add_listing_screen.dart';
import 'listing_detail_screen.dart';

class MarketTab extends StatefulWidget {
  const MarketTab({super.key});

  @override
  State<MarketTab> createState() => _MarketTabState();
}

class _MarketTabState extends State<MarketTab> {
  final AppState _state = AppState();
  final _searchController = TextEditingController();

  static const List<String> _categories = [
    'Всички',
    'Крила',
    'Бордове',
    'Барове',
    'Трапци',
    'Неопрени',
    'Foil / Wing',
  ];

  static const List<String> _conditions = [
    'Всички',
    'Ново',
    'Употребявано',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = _state.listingSearchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: () => _state.loadListings(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (q) => _state.loadListings(search: q),
                      decoration: const InputDecoration(
                        hintText: 'Търси екипировка...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Само запазени',
                    style: IconButton.styleFrom(
                      backgroundColor: _state.listingOnlySaved
                          ? PwrZoneColors.clubGold.withValues(alpha: 0.2)
                          : PwrZoneColors.surfaceElevated,
                    ),
                    icon: Icon(
                      _state.listingOnlySaved
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: _state.listingOnlySaved
                          ? PwrZoneColors.clubGold
                          : PwrZoneColors.textMuted,
                    ),
                    onPressed: () => _state.loadListings(
                      onlySaved: !_state.listingOnlySaved,
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AddListingScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Нова обява'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Category chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: _state.listingCategoryFilter == cat,
                        onSelected: (_) => _state.loadListings(category: cat),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),

              // Condition chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _conditions.map((cond) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cond),
                        selected: _state.listingConditionFilter == cond,
                        onSelected: (_) =>
                            _state.loadListings(condition: cond),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              if (_state.isLoadingMarket && _state.listings.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_state.marketError != null && _state.listings.isEmpty)
                StatusBanner(message: _state.marketError!)
              else if (_state.listings.isEmpty)
                const EmptyStateView(
                  icon: Icons.storefront_outlined,
                  title: 'Няма намерени обяви',
                  subtitle: 'Променете филтрите или добавете първата обява.',
                )
              else
                ..._state.listings.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildListingCard(item),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListingCard(MarketplaceListing item) {
    return PwrCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: item)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.primaryImageUrl != null) ...[
            PwrMediaPreview(url: item.primaryImageUrl!, height: 150),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${item.priceBgn.toStringAsFixed(0)} лв.',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: PwrZoneColors.primaryCyan,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '(${item.priceEur.toStringAsFixed(0)} EUR)',
                          style: const TextStyle(
                            fontSize: 13,
                            color: PwrZoneColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  item.isSavedByCurrentUser
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                  color: item.isSavedByCurrentUser
                      ? PwrZoneColors.clubGold
                      : PwrZoneColors.textMuted,
                ),
                onPressed: () => _state.toggleSaveListing(item.id),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (item.isSold)
                const VerifiedClubBadge(
                  label: 'ПРОДАДЕНО',
                  color: PwrZoneColors.errorRose,
                  icon: Icons.sell_outlined,
                ),
              VerifiedClubBadge(
                label: item.category,
                color: PwrZoneColors.oceanBlue,
                icon: Icons.category_outlined,
              ),
              VerifiedClubBadge(
                label: item.condition,
                color: PwrZoneColors.primaryCyan,
                icon: Icons.check_circle_outline,
              ),
              if (item.sellerClubName != null)
                VerifiedClubBadge(
                  label: item.sellerClubName!,
                  color: PwrZoneColors.verifiedEmerald,
                  icon: Icons.verified,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: PwrZoneColors.textSubtle,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${item.location} • ${item.sellerName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: PwrZoneColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
