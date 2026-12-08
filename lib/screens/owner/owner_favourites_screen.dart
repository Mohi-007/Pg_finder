import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pg_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';

/// Owner only sees aggregate favourite counts — never user identities or personal info.
class OwnerFavouritesScreen extends StatefulWidget {
  const OwnerFavouritesScreen({super.key});

  @override
  State<OwnerFavouritesScreen> createState() => _OwnerFavouritesScreenState();
}

class _OwnerFavouritesScreenState extends State<OwnerFavouritesScreen> {
  List<PgModel> _myPgs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = context.read<AuthProvider>();
    if (auth.user == null) return;
    setState(() => _loading = true);
    final list =
        await context.read<PgProvider>().loadOwnerPgs(auth.user!.uid);
    if (mounted) {
      setState(() {
        _myPgs = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalFavs =
        _myPgs.fold<int>(0, (sum, p) => sum + p.favouriteCount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Favourite Insights'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _myPgs.isEmpty
              ? const EmptyState(
                  title: 'No listings yet',
                  message:
                      'Publish a PG listing to track aggregate favourite counts.',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppTheme.primaryBlue, AppTheme.lightBlue],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Total Favourites Across Listings',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$totalFavs',
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.lock_outline,
                                    size: 14, color: Colors.white70),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Only aggregate counts are shown. User identities are never revealed.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white70,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Per Listing Breakdown',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ..._myPgs.map(
                        (pg) => Card(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.subtleSurface(context),
                              child: const Icon(Icons.home_work,
                                  color: AppTheme.primaryBlue),
                            ),
                            title: Text(
                              pg.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              pg.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryBlue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.favorite,
                                      size: 14, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${pg.favouriteCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
