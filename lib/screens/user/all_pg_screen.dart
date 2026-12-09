import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/pg_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/pg_card.dart';
import '../common/compare_screen.dart';
import '../common/pg_detail_screen.dart';

class AllPgScreen extends StatefulWidget {
  const AllPgScreen({super.key});

  @override
  State<AllPgScreen> createState() => _AllPgScreenState();
}

class _AllPgScreenState extends State<AllPgScreen> {
  final _search = TextEditingController();
  bool _mapMode = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pg = context.read<PgProvider>();
      final auth = context.read<AuthProvider>();
      pg.loadAll(user: auth.user);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _showFilters() {
    final pg = context.read<PgProvider>();
    String? gender = pg.filterGender;
    bool? ac = pg.filterAc;
    String? food = pg.filterFood;
    String? sharing = pg.filterSharing;
    final rentCtrl = TextEditingController(
      text:
          pg.filterRentMax != null ? pg.filterRentMax!.toStringAsFixed(0) : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Filter PGs',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      initialValue: gender,
                      decoration:
                          const InputDecoration(labelText: 'Gender Category'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Any')),
                        ...AppConstants.pgGenderCategories.map(
                            (g) => DropdownMenuItem(value: g, child: Text(g))),
                      ],
                      onChanged: (v) => setModal(() => gender = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<bool?>(
                      initialValue: ac,
                      decoration:
                          const InputDecoration(labelText: 'AC / Non-AC'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Any')),
                        DropdownMenuItem(value: true, child: Text('AC only')),
                        DropdownMenuItem(value: false, child: Text('Non-AC')),
                      ],
                      onChanged: (v) => setModal(() => ac = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: food,
                      decoration: const InputDecoration(labelText: 'Food'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Any')),
                        ...AppConstants.foodOptions.map(
                            (f) => DropdownMenuItem(value: f, child: Text(f))),
                      ],
                      onChanged: (v) => setModal(() => food = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String?>(
                      initialValue: sharing,
                      decoration: const InputDecoration(labelText: 'Sharing'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Any')),
                        ...AppConstants.sharingTypes.map(
                            (s) => DropdownMenuItem(value: s, child: Text(s))),
                      ],
                      onChanged: (v) => setModal(() => sharing = v),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: rentCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Max Rent (₹)'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _search.clear();
                              pg.clearFilters();
                              Navigator.pop(ctx);
                            },
                            child: const Text('Reset All'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              pg.setFilters(
                                gender: gender,
                                ac: ac,
                                food: food,
                                sharing: sharing,
                                rentMax: double.tryParse(rentCtrl.text.trim()),
                              );
                              Navigator.pop(ctx);
                            },
                            child: const Text('Apply'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pgProvider = context.watch<PgProvider>();
    final favProvider = context.watch<FavouriteProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('All PGs'),
        actions: [
          IconButton(
            tooltip: _mapMode ? 'Show list' : 'Show map',
            icon: Icon(_mapMode ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _mapMode = !_mapMode),
          ),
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
            icon: Badge(
              isLabelVisible: pgProvider.hasActiveFilters,
              child: const Icon(Icons.tune),
            ),
            tooltip: 'Filters',
            onPressed: _showFilters,
          ),
        ],
      ),
      body: LoadingOverlay(
        isLoading: pgProvider.isLoading,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search by PG name, area, or gender',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            pgProvider.setSearch('');
                          },
                        )
                      : null,
                ),
                onChanged: (v) {
                  setState(() {});
                  pgProvider.setSearch(v);
                },
              ),
            ),
            if (pgProvider.hasActiveFilters)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const Text('Filters active',
                        style: TextStyle(fontSize: 12.5)),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _search.clear();
                        pgProvider.clearFilters();
                      },
                      child: const Text('Clear Filters'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _mapMode
                  ? _buildMap(pgProvider.pgs)
                  : pgProvider.pgs.isEmpty && !pgProvider.isLoading
                      ? EmptyState(
                          title: pgProvider.allUnfilteredPgs.isEmpty
                              ? 'No PG listings yet'
                              : 'No PGs match your filters',
                          message: pgProvider.allUnfilteredPgs.isEmpty
                              ? 'No owners have published a PG yet. Photos and map locations will appear here when listings are added.'
                              : 'Try clearing filters or searching another area.',
                          actionLabel: pgProvider.allUnfilteredPgs.isEmpty
                              ? 'Refresh'
                              : 'Clear Filters',
                          onAction: pgProvider.allUnfilteredPgs.isEmpty
                              ? () => pgProvider.loadAll(user: auth.user)
                              : () {
                                  _search.clear();
                                  pgProvider.clearFilters();
                                },
                        )
                      : RefreshIndicator(
                          onRefresh: () => pgProvider.loadAll(user: auth.user),
                          child: ListView.builder(
                            padding: const EdgeInsets.only(bottom: 16),
                            itemCount: pgProvider.pgs.length,
                            itemBuilder: (_, i) {
                              final pg = pgProvider.pgs[i];
                              return PgCard(
                                pg: pg,
                                isFavourite: favProvider.isFav(pg.id),
                                showMatchScore: true,
                                showCompare: true,
                                isCompareSelected:
                                    favProvider.compareIds.contains(pg.id),
                                onCompareToggle: () =>
                                    favProvider.toggleCompare(pg.id),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => PgDetailScreen(pgId: pg.id),
                                  ),
                                ),
                                onFavourite: auth.user == null
                                    ? null
                                    : () => favProvider.toggle(
                                        auth.user!.uid, pg.id),
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(List<PgModel> pgs) {
    if (kIsWeb) {
      return Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'Interactive maps need a Google Maps web API key. Select a listing to view its map.',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: pgs.length,
              itemBuilder: (context, index) {
                final pg = pgs[index];
                return ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(pg.name),
                  subtitle: Text('${pg.address} • ${pg.rentDisplay}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PgDetailScreen(pgId: pg.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }
    final mappable = pgs
        .where((pg) =>
            pg.latitude != 0 &&
            pg.longitude != 0 &&
            pg.latitude >= -90 &&
            pg.latitude <= 90 &&
            pg.longitude >= -180 &&
            pg.longitude <= 180)
        .toList();
    final initialTarget = mappable.isNotEmpty
        ? LatLng(mappable.first.latitude, mappable.first.longitude)
        : const LatLng(12.9716, 77.5946);

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition:
              CameraPosition(target: initialTarget, zoom: 12),
          markers: mappable.map((pg) {
            return Marker(
              markerId: MarkerId(pg.id),
              position: LatLng(pg.latitude, pg.longitude),
              infoWindow: InfoWindow(
                title: pg.name,
                snippet: pg.rentDisplay,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PgDetailScreen(pgId: pg.id),
                  ),
                ),
              ),
            );
          }).toSet(),
          myLocationButtonEnabled: false,
          mapToolbarEnabled: true,
        ),
        if (mappable.isEmpty)
          const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('No PG listings with map locations yet.'),
              ),
            ),
          ),
      ],
    );
  }
}
