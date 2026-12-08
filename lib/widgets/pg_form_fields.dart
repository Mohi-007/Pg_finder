import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import '../services/pg_service.dart';
import '../theme/app_theme.dart';
import '../utils/constants.dart';
import '../utils/validators.dart';
import 'smart_pg_image.dart';

/// Reusable form section for creating or editing a PG listing.
class PgFormSection extends StatefulWidget {
  final TextEditingController pgNameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController rentMinCtrl;
  final TextEditingController rentMaxCtrl;
  final TextEditingController descriptionCtrl;

  final String genderCategory;
  final ValueChanged<String> onGenderChanged;
  final String foodPreference;
  final ValueChanged<String> onFoodChanged;
  final bool hasAc;
  final ValueChanged<bool> onAcChanged;
  final bool hasNonAc;
  final ValueChanged<bool> onNonAcChanged;
  final List<String> sharingTypes;
  final List<String> amenities;
  final List<String> existingImageUrls;
  final List<File> newImages;
  final double? latitude;
  final double? longitude;
  final void Function(double lat, double lng) onCoordinatesChanged;
  final VoidCallback onImagesChanged;
  final bool showContactFields;

  const PgFormSection({
    super.key,
    required this.pgNameCtrl,
    required this.phoneCtrl,
    required this.emailCtrl,
    required this.addressCtrl,
    required this.rentMinCtrl,
    required this.rentMaxCtrl,
    required this.descriptionCtrl,
    required this.genderCategory,
    required this.onGenderChanged,
    required this.foodPreference,
    required this.onFoodChanged,
    required this.hasAc,
    required this.onAcChanged,
    required this.hasNonAc,
    required this.onNonAcChanged,
    required this.sharingTypes,
    required this.amenities,
    required this.existingImageUrls,
    required this.newImages,
    required this.latitude,
    required this.longitude,
    required this.onCoordinatesChanged,
    required this.onImagesChanged,
    this.showContactFields = true,
  });

  @override
  State<PgFormSection> createState() => _PgFormSectionState();
}

class _PgFormSectionState extends State<PgFormSection> {
  final PgService _pgService = PgService();
  bool _locating = false;

  Future<void> _useGps() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
      widget.onCoordinatesChanged(pos.latitude, pos.longitude);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Location error: $e')));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _lookupFromAddress() async {
    final addr = widget.addressCtrl.text.trim();
    if (addr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an address or area name first')),
      );
      return;
    }
    setState(() => _locating = true);
    final coords = await _pgService.resolveLocationQuery(addr);
    if (mounted) setState(() => _locating = false);
    if (coords != null) {
      widget.onCoordinatesChanged(coords.latitude, coords.longitude);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not locate address. Try GPS or enter a city like Bengaluru.'),
        ),
      );
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 75);
    if (files.isNotEmpty) {
      widget.newImages.addAll(files.map((x) => File(x.path)));
      widget.onImagesChanged();
    }
  }

  void _addSamplePhotos() {
    for (final path in AppAssets.defaultPgGallery) {
      if (!widget.existingImageUrls.contains(path)) {
        widget.existingImageUrls.add(path);
      }
    }
    widget.onImagesChanged();
  }

  @override
  Widget build(BuildContext context) {
    final totalPhotos =
        widget.existingImageUrls.length + widget.newImages.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.pgNameCtrl,
          decoration: const InputDecoration(
            labelText: 'PG Name',
            prefixIcon: Icon(Icons.home_work_outlined),
          ),
          validator: (v) => Validators.required(v, 'PG Name'),
        ),
        if (widget.showContactFields) ...[
          const SizedBox(height: 12),
          TextFormField(
            controller: widget.phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'PG Contact (10-digit Phone)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: Validators.phone,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: widget.emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'PG Contact Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: Validators.email,
          ),
        ],
        const SizedBox(height: 12),
        TextFormField(
          controller: widget.addressCtrl,
          decoration: const InputDecoration(
            labelText: 'Full Address / Area / City',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          validator: (v) => Validators.required(v, 'Address'),
          maxLines: 2,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.subtleSurface(context),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.pin_drop,
                      size: 18, color: AppTheme.primaryBlue),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.latitude == null
                          ? 'Map coordinates not set'
                          : 'Lat: ${widget.latitude!.toStringAsFixed(4)}, Lng: ${widget.longitude!.toStringAsFixed(4)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: _locating ? null : _useGps,
                    icon: _locating
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.my_location, size: 16),
                    label: const Text('Use GPS'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _locating ? null : _lookupFromAddress,
                    icon: const Icon(Icons.search, size: 16),
                    label: const Text('From Address'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: widget.rentMinCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rent Min (₹)'),
                validator: Validators.rent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: widget.rentMaxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rent Max (₹)'),
                validator: (v) {
                  final base = Validators.rent(v);
                  if (base != null) return base;
                  final minVal = double.tryParse(widget.rentMinCtrl.text) ?? 0;
                  final maxVal = double.tryParse(v!) ?? 0;
                  if (maxVal < minVal) return 'Must be >= Min';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: widget.genderCategory,
          decoration: const InputDecoration(labelText: 'Gender Category'),
          items: AppConstants.pgGenderCategories
              .map((g) => DropdownMenuItem(value: g, child: Text(g)))
              .toList(),
          onChanged: (v) {
            if (v != null) widget.onGenderChanged(v);
          },
        ),
        const SizedBox(height: 12),
        const Text('Sharing Types',
            style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: AppConstants.sharingTypes.map((s) {
            final sel = widget.sharingTypes.contains(s);
            return FilterChip(
              label: Text(s),
              selected: sel,
              onSelected: (v) {
                setState(() {
                  if (v) {
                    widget.sharingTypes.add(s);
                  } else {
                    widget.sharingTypes.remove(s);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('AC Rooms Available'),
          value: widget.hasAc,
          onChanged: widget.onAcChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Non-AC Rooms Available'),
          value: widget.hasNonAc,
          onChanged: widget.onNonAcChanged,
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: widget.foodPreference,
          decoration: const InputDecoration(labelText: 'Food Preference'),
          items: AppConstants.foodOptions
              .map((f) => DropdownMenuItem(value: f, child: Text(f)))
              .toList(),
          onChanged: (v) {
            if (v != null) widget.onFoodChanged(v);
          },
        ),
        const SizedBox(height: 12),
        const Text('Amenities', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: AppConstants.amenitiesList.map((a) {
            final sel = widget.amenities.contains(a);
            return FilterChip(
              label: Text(a),
              selected: sel,
              onSelected: (v) {
                setState(() {
                  if (v) {
                    widget.amenities.add(a);
                  } else {
                    widget.amenities.remove(a);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: widget.descriptionCtrl,
          decoration: const InputDecoration(
            labelText: 'Description (optional)',
            alignLabelWithHint: true,
          ),
          maxLines: 3,
        ),
        const SizedBox(height: 14),
        Text(
          'PG Photos ($totalPhotos selected)',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _pickImages,
              icon: const Icon(Icons.add_photo_alternate),
              label: const Text('Pick from Gallery'),
            ),
            TextButton.icon(
              onPressed: _addSamplePhotos,
              icon: const Icon(Icons.collections_outlined),
              label: const Text('Use Sample Photos'),
            ),
          ],
        ),
        if (totalPhotos > 0) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...widget.existingImageUrls.asMap().entries.map((e) {
                  return _photoTile(
                    child: SmartPgImage(source: e.value, width: 92, height: 92),
                    onRemove: () {
                      widget.existingImageUrls.removeAt(e.key);
                      widget.onImagesChanged();
                    },
                  );
                }),
                ...widget.newImages.asMap().entries.map((e) {
                  return _photoTile(
                    child: Image.file(
                      e.value,
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                    ),
                    onRemove: () {
                      widget.newImages.removeAt(e.key);
                      widget.onImagesChanged();
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _photoTile({
    required Widget child,
    required VoidCallback onRemove,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: child,
          ),
          Positioned(
            top: 2,
            right: 2,
            child: InkWell(
              onTap: onRemove,
              child: const CircleAvatar(
                radius: 11,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
