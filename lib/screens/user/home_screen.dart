import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/quote_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/featured_pg.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/pg_card.dart';
import '../../widgets/quote_card.dart';
import '../common/compare_screen.dart';
import '../common/pg_detail_screen.dart';

class UserHomeScreen extends StatefulWidget {
  final VoidCallback? onBrowseAll;

  const UserHomeScreen({super.key, this.onBrowseAll});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final QuoteService _quoteService = QuoteService();
  final TextEditingController _locationCtrl = TextEditingController();
  Quote? _quote;
  String _locationLabel = 'Detecting your location...';
  bool _locationError = false;
  double? _activeLat;
  double? _activeLng;

  static const List<String> _quickLocations = [
    'Koramangala',
    'Indiranagar',
    'HSR Layout',
    'Whitefield',
    'Electronic City',
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    await _quoteService.load();
    final today = _quoteService.getTodayQuote();
    if (mounted) setState(() => _quote = today);
    await _quoteService.syncHomeWidget(today);
    await _detectGpsAndLoad();
  }

  Future<void> _detectGpsAndLoad() async {
    final pgProvider = context.read<PgProvider>();
    final auth = context.read<AuthProvider>();
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationLabel = 'Location permission denied — search an area below';
          _locationError = true;
        });
        await pgProvider.loadAll(user: auth.user);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      _activeLat = pos.latitude;
      _activeLng = pos.longitude;
      final label =
          await pgProvider.getAddressLabel(pos.latitude, pos.longitude);
      if (mounted) {
        setState(() {
          _locationLabel = label;
          _locationError = false;
        });
      }
      await pgProvider.loadNearby(
        pos.latitude,
        pos.longitude,
        user: auth.user,
      );
      await pgProvider.loadAll(user: auth.user);
    } catch (_) {
      if (mounted) {
        setState(() {
          _locationLabel = 'GPS unavailable — showing area search';
          _locationError = true;
        });
      }
      // Default to Bengaluru city center if GPS is unavailable on emulator, or keep nearby empty if searched
      await pgProvider.loadAll(user: auth.user);
    }
  }

  Future<void> _searchLocation([String? preset]) async {
    final query = (preset ?? _locationCtrl.text).trim();
    if (query.isEmpty) return;
    if (preset != null) {
      _locationCtrl.text = preset;
    }
    FocusScope.of(context).unfocus();

    final pgProvider = context.read<PgProvider>();
    final auth = context.read<AuthProvider>();
    final coords = await pgProvider.searchLocation(query);
    if (!mounted) return;
    if (coords == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not find location "$query"')),
      );
      return;
    }
    _activeLat = coords.latitude;
    _activeLng = coords.longitude;
    setState(() {
      _locationLabel = 'Searching near $query';
      _locationError = false;
    });
    await pgProvider.loadNearby(
      coords.latitude,
      coords.longitude,
      user: auth.user,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pgProvider = context.watch<PgProvider>();
    final favProvider = context.watch<FavouriteProvider>();
    final auth = context.watch<AuthProvider>();

    final hasSearchedOrGps = _activeLat != null && _activeLng != null;
    final list = hasSearchedOrGps ? pgProvider.nearby : pgProvider.pgs;
    final featured = FeaturedPg.forWeek(
      pgProvider.allUnfilteredPgs,
      DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('PG Finder'),
        actions: [
          if (favProvider.compareCount >= 2)
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CompareScreen(
                    pgs: favProvider.resolveComparePgs(pgProvider.pgs),
                  ),
                ),
              ),
              icon: const Icon(Icons.compare_arrows, color: Colors.white),
              label: Text(
                'Compare (${favProvider.compareCount})',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Detect GPS Location',
            onPressed: _detectGpsAndLoad,
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: pgProvider.isLoading,
        child: RefreshIndicator(
          onRefresh: () => hasSearchedOrGps
              ? pgProvider.loadNearby(_activeLat!, _activeLng!, user: auth.user)
              : _detectGpsAndLoad(),
          child: CustomScrollView(
            slivers: [
              if (_quote != null)
                SliverToBoxAdapter(child: QuoteCard(quote: _quote!)),
              if (featured != null)
                SliverToBoxAdapter(
                  child: Card(
                    margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.workspace_premium_outlined),
                      ),
                      title: const Text(
                        'PG of the week',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${featured.name} • ${featured.rentDisplay}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PgDetailScreen(pgId: featured.id),
                        ),
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _locationError
                                ? Icons.location_off_outlined
                                : Icons.location_on,
                            color: _locationError
                                ? AppTheme.warning
                                : AppTheme.primaryBlue,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _locationLabel,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _locationError
                                    ? AppTheme.warning
                                    : AppTheme.secondaryText(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _locationCtrl,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchLocation(),
                        decoration: InputDecoration(
                          hintText: 'Search city or area (e.g. Koramangala)',
                          prefixIcon: const Icon(Icons.place_outlined),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _searchLocation,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _quickLocations.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final place = _quickLocations[i];
                            return ActionChip(
                              backgroundColor: AppTheme.primaryBlue,
                              side: BorderSide(color: AppTheme.primaryBlue),
                              labelStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                              label: Text(place),
                              onPressed: () => _searchLocation(place),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        hasSearchedOrGps ? 'Nearby PGs' : 'Recommended PGs',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${list.length} found',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.secondaryText(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (pgProvider.error != null && list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load PGs',
                    message: pgProvider.error!,
                    actionLabel: 'Retry',
                    onAction: _detectGpsAndLoad,
                  ),
                )
              else if (list.isEmpty && !pgProvider.isLoading)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    title: pgProvider.allUnfilteredPgs.isEmpty
                        ? 'No PG listings yet'
                        : 'No PGs found nearby',
                    message: pgProvider.allUnfilteredPgs.isEmpty
                        ? 'No owners have published a PG yet. Photos and map locations will appear here when listings are added.'
                        : 'There are no Paying Guest listings within 15 km of this location.',
                    actionLabel: 'Browse All PGs',
                    onAction: widget.onBrowseAll,
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final pg = list[index];
                      return PgCard(
                        pg: pg,
                        isFavourite: favProvider.isFav(pg.id),
                        showMatchScore: true,
                        showCompare: true,
                        isCompareSelected:
                            favProvider.compareIds.contains(pg.id),
                        onCompareToggle: () => favProvider.toggleCompare(pg.id),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PgDetailScreen(pgId: pg.id),
                          ),
                        ),
                        onFavourite: auth.user == null
                            ? null
                            : () => favProvider.toggle(auth.user!.uid, pg.id),
                      );
                    },
                    childCount: list.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
