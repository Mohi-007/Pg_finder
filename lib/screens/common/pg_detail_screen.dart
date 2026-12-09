import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import '../../widgets/pg_reviews_section.dart';
import '../../widgets/smart_pg_image.dart';

class PgDetailScreen extends StatefulWidget {
  final String pgId;
  const PgDetailScreen({super.key, required this.pgId});

  @override
  State<PgDetailScreen> createState() => _PgDetailScreenState();
}

class _PgDetailScreenState extends State<PgDetailScreen> {
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      context.read<PgProvider>().loadById(widget.pgId, user: auth.user);
    });
  }

  Future<void> _launchUri(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pgProvider = context.watch<PgProvider>();
    final fav = context.watch<FavouriteProvider>();
    final auth = context.watch<AuthProvider>();
    final pg = pgProvider.selected;

    if (pgProvider.isLoading && (pg == null || pg.id != widget.pgId)) {
      return Scaffold(
        appBar: AppBar(title: const Text('PG Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (pg == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('PG Details')),
        body: const Center(child: Text('PG listing not found.')),
      );
    }

    final gallery =
        pg.imageUrls.isNotEmpty ? pg.imageUrls : [AppAssets.pgExterior1];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 270,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CarouselSlider(
                    options: CarouselOptions(
                      height: 310,
                      viewportFraction: 1,
                      autoPlay: gallery.length > 1,
                      onPageChanged: (idx, _) =>
                          setState(() => _galleryIndex = idx),
                    ),
                    items: gallery
                        .map((src) => SmartPgImage(
                              source: src,
                              width: double.infinity,
                            ))
                        .toList(),
                  ),
                  if (gallery.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: AnimatedSmoothIndicator(
                          activeIndex: _galleryIndex,
                          count: gallery.length,
                          effect: const ExpandingDotsEffect(
                            dotHeight: 7,
                            dotWidth: 7,
                            activeDotColor: Colors.white,
                            dotColor: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Share PG',
                icon: const Icon(Icons.share_outlined, color: Colors.white),
                onPressed: () {
                  final mapsUrl =
                      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${pg.name}, ${pg.address}')}';
                  Share.share(
                    '${pg.name}\n${pg.rentDisplay}\n${pg.address}\n$mapsUrl',
                    subject: 'PG listing: ${pg.name}',
                  );
                },
              ),
              if (auth.user != null && auth.isUser)
                IconButton(
                  icon: Icon(
                    fav.isFav(pg.id) ? Icons.favorite : Icons.favorite_border,
                    color: fav.isFav(pg.id) ? Colors.redAccent : Colors.white,
                  ),
                  onPressed: () => fav.toggle(auth.user!.uid, pg.id),
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          pg.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (pg.matchScore != null && auth.isUser)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: pg.matchScore! >= 75
                                ? AppTheme.success
                                : pg.matchScore! >= 50
                                    ? AppTheme.warning
                                    : AppTheme.error,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${pg.matchScore!.toStringAsFixed(0)}% Match',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    pg.rentDisplay,
                    style: const TextStyle(
                      fontSize: 19,
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on,
                          size: 18, color: AppTheme.primaryBlue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          pg.address,
                          style: const TextStyle(fontSize: 14, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _launchUri('tel:${pg.phone}'),
                          icon: const Icon(Icons.phone, size: 18),
                          label: Text(pg.phone),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launchUri('mailto:${pg.email}'),
                          icon: const Icon(Icons.email_outlined, size: 18),
                          label: const Text('Email Owner'),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  const Text(
                    'Room & Food Features',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip(context, pg.genderCategory),
                      ...pg.sharingTypes.map((s) => _chip(context, s)),
                      if (pg.hasAc) _chip(context, 'AC Available'),
                      if (pg.hasNonAc) _chip(context, 'Non-AC Available'),
                      _chip(context, 'Food: ${pg.foodPreference}'),
                    ],
                  ),
                  if (pg.amenities.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Amenities',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: pg.amenities
                          .map((a) => _chip(context, a, icon: Icons.check))
                          .toList(),
                    ),
                  ],
                  if (pg.description != null &&
                      pg.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'About this PG',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pg.description!,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: AppTheme.secondaryText(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text(
                        'Location & Map',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => _launchUri(
                          'https://www.google.com/maps/search/?api=1&query=${pg.latitude},${pg.longitude}',
                        ),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: const Text('Open Maps'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 210,
                      child: kIsWeb
                          ? ColoredBox(
                              color: AppTheme.subtleSurface(context),
                              child: const Center(
                                child: Text(
                                  'Use “Open Maps” to see this location on the web.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : GoogleMap(
                              initialCameraPosition: CameraPosition(
                                target: pg.latLng,
                                zoom: 15,
                              ),
                              markers: {
                                Marker(
                                  markerId: MarkerId(pg.id),
                                  position: pg.latLng,
                                  infoWindow: InfoWindow(
                                    title: pg.name,
                                    snippet: pg.address,
                                  ),
                                ),
                              },
                              zoomControlsEnabled: false,
                              myLocationButtonEnabled: false,
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Coordinates: ${pg.latitude.toStringAsFixed(4)}, ${pg.longitude.toStringAsFixed(4)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.secondaryText(context),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PgReviewsSection(pgId: pg.id),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, {IconData? icon}) {
    return Chip(
      avatar: icon != null
          ? Icon(icon, size: 15, color: AppTheme.primaryBlue)
          : null,
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
      backgroundColor: AppTheme.subtleSurface(context),
      visualDensity: VisualDensity.compact,
    );
  }
}
