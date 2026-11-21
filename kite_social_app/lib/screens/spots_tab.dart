import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'add_spot_screen.dart';
import 'country_chat_screen.dart';
import 'spot_detail_screen.dart';

class SpotsTab extends StatefulWidget {
  const SpotsTab({super.key});

  @override
  State<SpotsTab> createState() => _SpotsTabState();
}

class _SpotsTabState extends State<SpotsTab> {
  final AppState _state = AppState();
  final _searchController = TextEditingController();

  static const List<String> _countries = [
    'България',
    'Гърция',
    'Турция',
    'Всички',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.text = _state.spotSearchQuery;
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
        final activeCountry = _state.spotCountryFilter == 'Всички'
            ? 'България'
            : _state.spotCountryFilter;

        return RefreshIndicator(
          onRefresh: () => _state.loadSpots(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (q) => _state.loadSpots(search: q),
                      decoration: InputDecoration(
                        hintText: 'Търси спот или регион...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  _state.loadSpots(search: '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AddSpotScreen()),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Нов спот'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Country filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _countries.map((country) {
                    final selected = _state.spotCountryFilter == country;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(country),
                        selected: selected,
                        onSelected: (_) => _state.loadSpots(country: country),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),

              // WaterType filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Всички води'),
                        selected: _state.spotWaterTypeFilter == null,
                        onSelected: (_) =>
                            _state.loadSpots(clearWaterType: true),
                      ),
                    ),
                    ...WaterTypeInfo.labels.entries.map((entry) {
                      final selected = _state.spotWaterTypeFilter == entry.key;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: selected,
                          onSelected: (_) => _state.loadSpots(
                            waterType: entry.key,
                            clearWaterType: selected,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Dynamic pinned Country Chat card
              PwrCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CountryChatScreen(country: activeCountry),
                  ),
                ),
                borderColor: PwrZoneColors.primaryCyan.withValues(alpha: 0.45),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: PwrZoneColors.primaryCyan.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.forum_outlined,
                        color: PwrZoneColors.primaryCyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Общност: $activeCountry',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Отвори чата за вятър и условия в реално време',
                            style: TextStyle(
                              fontSize: 12,
                              color: PwrZoneColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      color: PwrZoneColors.primaryCyan,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (_state.isLoadingSpots && _state.spots.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_state.spotsError != null && _state.spots.isEmpty)
                StatusBanner(message: _state.spotsError!)
              else if (_state.spots.isEmpty)
                const EmptyStateView(
                  icon: Icons.place_outlined,
                  title: 'Няма намерени спотове',
                  subtitle: 'Опитайте друг филтър или добавете нов спот.',
                )
              else
                ..._state.spots.map((spot) {
                  final club = _state.clubsBySpotId[spot.id];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PwrCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SpotDetailScreen(spot: spot),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: PwrZoneColors.oceanBlue.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.waves,
                                  color: PwrZoneColors.primaryCyan,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      spot.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${spot.country}${spot.region != null && spot.region!.isNotEmpty ? ', ${spot.region}' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: PwrZoneColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: PwrZoneColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: PwrZoneColors.border,
                                  ),
                                ),
                                child: Text(
                                  '${spot.sessionsCount} сесии',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: PwrZoneColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              VerifiedClubBadge(
                                label: spot.waterTypeDisplay,
                                color: PwrZoneColors.primaryCyan,
                                icon: Icons.water,
                              ),
                              if (spot.bestWindDirections != null &&
                                  spot.bestWindDirections!.isNotEmpty)
                                VerifiedClubBadge(
                                  label: spot.bestWindDirections!,
                                  color: PwrZoneColors.oceanBlue,
                                  icon: Icons.air,
                                ),
                              if (club != null)
                                VerifiedClubBadge(
                                  label: club.name,
                                  color: PwrZoneColors.verifiedEmerald,
                                  icon: Icons.verified,
                                )
                              else
                                const VerifiedClubBadge(
                                  label: 'Без регистриран клуб',
                                  color: PwrZoneColors.textSubtle,
                                  icon: Icons.shield_outlined,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
