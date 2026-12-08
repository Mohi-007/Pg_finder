import 'package:flutter/material.dart';
import '../models/pg_model.dart';
import '../theme/app_theme.dart';
import 'smart_pg_image.dart';

class PgCard extends StatelessWidget {
  final PgModel pg;
  final VoidCallback? onTap;
  final VoidCallback? onFavourite;
  final bool isFavourite;
  final bool showMatchScore;
  final bool showCompare;
  final bool isCompareSelected;
  final VoidCallback? onCompareToggle;
  final Widget? trailingFooter;

  const PgCard({
    super.key,
    required this.pg,
    this.onTap,
    this.onFavourite,
    this.isFavourite = false,
    this.showMatchScore = false,
    this.showCompare = false,
    this.isCompareSelected = false,
    this.onCompareToggle,
    this.trailingFooter,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryColor = AppTheme.secondaryText(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Hero(
                    tag: 'pg_image_${pg.id}',
                    child: SmartPgImage(
                      source: pg.imageUrls.isNotEmpty ? pg.imageUrls.first : null,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                ),
                if (showMatchScore && pg.matchScore != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _scoreColor(pg.matchScore!),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome,
                              size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            '${pg.matchScore!.toStringAsFixed(0)}% Match',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      pg.genderCategory,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    children: [
                      if (showCompare)
                        _iconBtn(
                          icon: isCompareSelected
                              ? Icons.check_circle
                              : Icons.compare_arrows,
                          color: isCompareSelected
                              ? AppTheme.lightBlue
                              : Colors.white,
                          tooltip: 'Compare',
                          onPressed: onCompareToggle,
                        ),
                      if (showCompare && onFavourite != null)
                        const SizedBox(width: 6),
                      if (onFavourite != null)
                        _iconBtn(
                          icon: isFavourite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: isFavourite ? Colors.redAccent : Colors.white,
                          tooltip: 'Favourite',
                          onPressed: onFavourite,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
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
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        pg.rentDisplay,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 15, color: secondaryColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          pg.address,
                          style: TextStyle(fontSize: 12.5, color: secondaryColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (pg.distanceKm != null)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.subtleSurface(context),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${pg.distanceKm!.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.primaryBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pg.featuresSummary,
                    style: TextStyle(fontSize: 12.5, color: secondaryColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.phone_outlined,
                          size: 14, color: secondaryColor),
                      const SizedBox(width: 4),
                      Text(
                        pg.phone,
                        style: TextStyle(fontSize: 12.5, color: secondaryColor),
                      ),
                      const Spacer(),
                      if (showCompare)
                        InkWell(
                          onTap: onCompareToggle,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isCompareSelected
                                  ? AppTheme.primaryBlue
                                  : AppTheme.subtleSurface(context),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isCompareSelected ? 'Selected' : '+ Compare',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isCompareSelected
                                    ? Colors.white
                                    : AppTheme.primaryBlue,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (trailingFooter != null) ...[
                    const Divider(height: 18),
                    trailingFooter!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }

  Color _scoreColor(double score) {
    if (score >= 75) return AppTheme.success;
    if (score >= 50) return AppTheme.warning;
    return AppTheme.error;
  }
}
