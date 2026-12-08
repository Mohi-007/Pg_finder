import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';

/// Displays PG images reliably across asset paths, local files, and network URLs.
class SmartPgImage extends StatelessWidget {
  final String? source;
  final BoxFit fit;
  final double? width;
  final double? height;

  const SmartPgImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final path = source?.trim();
    if (path == null || path.isEmpty) {
      return _fallbackAsset();
    }

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _fallbackAsset(),
      );
    }

    if (path.startsWith('http://') || path.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: path,
        fit: fit,
        width: width,
        height: height,
        placeholder: (_, __) => Shimmer.fromColors(
          baseColor: AppTheme.subtleSurface(context),
          highlightColor: Colors.white.withValues(alpha: 0.6),
          child: Container(color: AppTheme.subtleSurface(context)),
        ),
        errorWidget: (_, __, ___) => _fallbackAsset(),
      );
    }

    final file = File(path);
    if (file.existsSync()) {
      return Image.file(
        file,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _fallbackAsset(),
      );
    }

    return _fallbackAsset();
  }

  Widget _fallbackAsset() {
    return Image.asset(
      AppAssets.pgExterior1,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (_, __, ___) => Container(
        color: AppTheme.softBlue,
        child: const Center(
          child: Icon(Icons.home_work, size: 48, color: AppTheme.primaryBlue),
        ),
      ),
    );
  }
}
