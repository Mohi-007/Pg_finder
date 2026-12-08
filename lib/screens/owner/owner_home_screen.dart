import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pg_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/quote_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pg_card.dart';
import '../../widgets/quote_card.dart';
import '../common/pg_detail_screen.dart';
import 'add_edit_pg_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  final QuoteService _quoteService = QuoteService();
  Quote? _quote;
  List<PgModel> _myPgs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _quoteService.load();
    final today = _quoteService.getTodayQuote();
    if (mounted) setState(() => _quote = today);
    await _quoteService.syncHomeWidget(today);
    await _load();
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

  Future<void> _openEditor([PgModel? pg]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddEditPgScreen(existingPg: pg)),
    );
    if (changed == true) {
      await _load();
    }
  }

  Future<void> _toggleVisibility(PgModel pg) async {
    final ok = await context
        .read<PgProvider>()
        .updatePg(pg.copyWith(isVisible: !pg.isVisible));
    if (ok) await _load();
  }

  Future<void> _confirmDelete(PgModel pg) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: Text('Are you sure you want to delete "${pg.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      final ok = await context.read<PgProvider>().deletePg(pg.id);
      if (ok) await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add PG'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  if (_quote != null)
                    SliverToBoxAdapter(child: QuoteCard(quote: _quote!)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Row(
                        children: [
                          Text(
                            'Your PG Listings (${_myPgs.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_myPgs.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        title: 'No listings yet',
                        message:
                            'Publish your first Paying Guest accommodation so users nearby can discover it.',
                        icon: Icons.home_work_outlined,
                        actionLabel: 'Add PG Listing',
                        onAction: () => _openEditor(),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final pg = _myPgs[index];
                          return PgCard(
                            pg: pg,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PgDetailScreen(pgId: pg.id),
                              ),
                            ),
                            trailingFooter: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: (pg.isVisible
                                            ? AppTheme.success
                                            : AppTheme.warning)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    pg.isVisible ? 'Visible' : 'Hidden',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: pg.isVisible
                                          ? AppTheme.success
                                          : AppTheme.warning,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: () => _toggleVisibility(pg),
                                  icon: Icon(
                                    pg.isVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 18,
                                  ),
                                  label: Text(pg.isVisible ? 'Hide' : 'Show'),
                                ),
                                TextButton.icon(
                                  onPressed: () => _openEditor(pg),
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Edit'),
                                ),
                                IconButton(
                                  onPressed: () => _confirmDelete(pg),
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppTheme.error, size: 20),
                                  tooltip: 'Delete Listing',
                                ),
                              ],
                            ),
                          );
                        },
                        childCount: _myPgs.length,
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 80)),
                ],
              ),
            ),
    );
  }
}
