import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pg_card.dart';
import '../common/compare_screen.dart';
import '../common/pg_detail_screen.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      if (auth.user != null) {
        context.read<FavouriteProvider>().load(auth.user!.uid);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final fav = context.watch<FavouriteProvider>();
    final auth = context.watch<AuthProvider>();
    final pgProvider = context.watch<PgProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourites'),
        actions: [
          if (fav.compareCount > 0)
            IconButton(
              icon: const Icon(Icons.clear_all),
              tooltip: 'Clear Compare Selection',
              onPressed: fav.clearCompare,
            ),
          if (fav.compareCount >= 2)
            TextButton.icon(
              onPressed: () {
                final pgs = fav.resolveComparePgs(pgProvider.allUnfilteredPgs);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CompareScreen(pgs: pgs)),
                );
              },
              icon: const Icon(Icons.compare_arrows, color: Colors.white),
              label: Text(
                'Compare (${fav.compareCount})',
                style: const TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: fav.isLoading
          ? const Center(child: CircularProgressIndicator())
          : fav.favourites.isEmpty
              ? const EmptyState(
                  title: 'No favourites yet',
                  message:
                      'Tap the heart icon on any PG card to save and compare your top choices.',
                  icon: Icons.favorite_border,
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      color: AppTheme.subtleSurface(context),
                      child: Row(
                        children: [
                          const Icon(Icons.compare_arrows,
                              size: 18, color: AppTheme.primaryBlue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              fav.compareCount < 2
                                  ? 'Select 2 or more PGs to compare side by side (${fav.compareCount} selected)'
                                  : '${fav.compareCount} PGs selected for comparison',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          if (auth.user != null) {
                            await fav.load(auth.user!.uid);
                          }
                        },
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: fav.favourites.length,
                          itemBuilder: (_, i) {
                            final pg = fav.favourites[i];
                            return PgCard(
                              pg: pg,
                              isFavourite: true,
                              showCompare: true,
                              isCompareSelected:
                                  fav.compareIds.contains(pg.id),
                              onCompareToggle: () => fav.toggleCompare(pg.id),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PgDetailScreen(pgId: pg.id),
                                ),
                              ),
                              onFavourite: () =>
                                  fav.toggle(auth.user!.uid, pg.id),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
