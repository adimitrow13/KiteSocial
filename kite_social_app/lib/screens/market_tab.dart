import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../utils/wind_math.dart';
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
    final pz = context.pz;

    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () => _state.loadListings(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Пазар',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: pz.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Само запазени',
                      style: IconButton.styleFrom(
                        backgroundColor: _state.listingOnlySaved
                            ? pz.goldSoft
                            : pz.card,
                      ),
                      icon: Icon(
                        _state.listingOnlySaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: _state.listingOnlySaved
                            ? pz.gold
                            : pz.textSecondary,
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
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Нова обява'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: pz.segBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: pz.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (q) => _state.loadListings(search: q),
                          decoration: InputDecoration(
                            hintText: 'Търси екипировка...',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: pz.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Category pills
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final cat = _categories[idx];
                      final selected = _state.listingCategoryFilter == cat;
                      return GestureDetector(
                        onTap: () => _state.loadListings(category: cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? pz.accent : pz.card,
                            borderRadius: BorderRadius.circular(999),
                            border: selected
                                ? null
                                : Border.all(color: pz.hairline, width: 0.5),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color:
                                  selected ? Colors.white : pz.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Condition pills
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _conditions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final cond = _conditions[idx];
                      final selected = _state.listingConditionFilter == cond;
                      return GestureDetector(
                        onTap: () => _state.loadListings(condition: cond),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? pz.accentSoft : pz.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected ? pz.accent : pz.hairline,
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            cond,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected ? pz.accent : pz.textSecondary,
                            ),
                          ),
                        ),
                      );
                    },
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
                  for (final item in _state.listings) ...[
                    _buildListingCard(item),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListingCard(MarketplaceListing item) {
    final pz = context.pz;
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
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: pz.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${WindMath.formatEur(item.displayPriceEur)} €',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pz.accent,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  item.isSavedByCurrentUser
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color:
                      item.isSavedByCurrentUser ? pz.gold : pz.textSecondary,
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
                VerifiedClubBadge(
                  label: 'ПРОДАДЕНО',
                  color: pz.red,
                  icon: Icons.sell_outlined,
                ),
              VerifiedClubBadge(
                label: item.category,
                color: pz.accent,
                icon: Icons.category_outlined,
              ),
              VerifiedClubBadge(
                label: item.condition,
                color: pz.green,
                icon: Icons.check_circle_outline,
              ),
              if (item.size != null && item.size!.isNotEmpty)
                VerifiedClubBadge(
                  label: item.size!,
                  color: pz.textSecondary,
                  icon: Icons.straighten_outlined,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 14,
                color: pz.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${item.location} · ${item.sellerName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: pz.textSecondary,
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
