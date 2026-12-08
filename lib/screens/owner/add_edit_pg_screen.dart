import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pg_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/pg_form_fields.dart';

class AddEditPgScreen extends StatefulWidget {
  final PgModel? existingPg;

  const AddEditPgScreen({super.key, this.existingPg});

  @override
  State<AddEditPgScreen> createState() => _AddEditPgScreenState();
}

class _AddEditPgScreenState extends State<AddEditPgScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pgName;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _rentMin;
  late final TextEditingController _rentMax;
  late final TextEditingController _description;

  late String _genderCategory;
  late String _foodPreference;
  late bool _hasAc;
  late bool _hasNonAc;
  late bool _isVisible;
  late List<String> _sharing;
  late List<String> _amenities;
  late List<String> _existingImages;
  final List<File> _newImages = [];
  double? _lat;
  double? _lng;

  bool get _isEditing => widget.existingPg != null;

  @override
  void initState() {
    super.initState();
    final pg = widget.existingPg;
    final owner = context.read<AuthProvider>().user;

    _pgName = TextEditingController(text: pg?.name ?? '');
    _phone = TextEditingController(text: pg?.phone ?? owner?.phone ?? '');
    _email = TextEditingController(text: pg?.email ?? owner?.email ?? '');
    _address = TextEditingController(text: pg?.address ?? '');
    _rentMin = TextEditingController(
        text: pg != null ? pg.rentMin.toStringAsFixed(0) : '');
    _rentMax = TextEditingController(
        text: pg != null ? pg.rentMax.toStringAsFixed(0) : '');
    _description = TextEditingController(text: pg?.description ?? '');

    _genderCategory = pg?.genderCategory ?? AppConstants.pgGenderCategories.first;
    _foodPreference = pg?.foodPreference ?? 'Both';
    _hasAc = pg?.hasAc ?? true;
    _hasNonAc = pg?.hasNonAc ?? true;
    _isVisible = pg?.isVisible ?? true;
    _sharing = List<String>.from(pg?.sharingTypes ?? []);
    _amenities = List<String>.from(pg?.amenities ?? []);
    _existingImages = List<String>.from(pg?.imageUrls ?? []);
    _lat = pg?.latitude;
    _lng = pg?.longitude;
  }

  @override
  void dispose() {
    for (final c in [
      _pgName,
      _phone,
      _email,
      _address,
      _rentMin,
      _rentMax,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lat == null || _lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set map coordinates')),
      );
      return;
    }
    if (_sharing.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one sharing type')),
      );
      return;
    }
    if (_existingImages.isEmpty && _newImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one PG photo')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final pgProvider = context.read<PgProvider>();
    if (auth.user == null) return;

    if (_isEditing) {
      final updated = widget.existingPg!.copyWith(
        name: _pgName.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        address: _address.text.trim(),
        latitude: _lat!,
        longitude: _lng!,
        rentMin: double.parse(_rentMin.text),
        rentMax: double.parse(_rentMax.text),
        genderCategory: _pgGenderSafe(_genderCategory),
        sharingTypes: List<String>.from(_sharing),
        hasAc: _hasAc,
        hasNonAc: _hasNonAc,
        foodPreference: _foodPreference,
        amenities: List<String>.from(_amenities),
        imageUrls: List<String>.from(_existingImages),
        isVisible: _isVisible,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
      );
      final ok = await pgProvider.updatePg(updated, images: _newImages);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PG listing updated!')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pgProvider.error ?? 'Update failed')),
        );
      }
    } else {
      final created = PgModel(
        id: '',
        ownerUid: auth.user!.uid,
        name: _pgName.text.trim(),
        phone: _phone.text.trim(),
        email: _email.text.trim(),
        address: _address.text.trim(),
        latitude: _lat!,
        longitude: _lng!,
        rentMin: double.parse(_rentMin.text),
        rentMax: double.parse(_rentMax.text),
        genderCategory: _pgGenderSafe(_genderCategory),
        sharingTypes: List<String>.from(_sharing),
        hasAc: _hasAc,
        hasNonAc: _hasNonAc,
        foodPreference: _foodPreference,
        amenities: List<String>.from(_amenities),
        imageUrls: List<String>.from(_existingImages),
        isVisible: _isVisible,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
      );
      final id = await pgProvider.createPg(created, _newImages);
      if (!mounted) return;
      if (id != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('New PG published!')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pgProvider.error ?? 'Publish failed')),
        );
      }
    }
  }

  String _pgGenderSafe(String val) =>
      AppConstants.pgGenderCategories.contains(val) ? val : 'Co-ed';

  @override
  Widget build(BuildContext context) {
    final pgProvider = context.watch<PgProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit PG Listing' : 'Add New PG'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PgFormSection(
              pgNameCtrl: _pgName,
              phoneCtrl: _phone,
              emailCtrl: _email,
              addressCtrl: _address,
              rentMinCtrl: _rentMin,
              rentMaxCtrl: _rentMax,
              descriptionCtrl: _description,
              genderCategory: _genderCategory,
              onGenderChanged: (v) => setState(() => _genderCategory = v),
              foodPreference: _foodPreference,
              onFoodChanged: (v) => setState(() => _foodPreference = v),
              hasAc: _hasAc,
              onAcChanged: (v) => setState(() => _hasAc = v),
              hasNonAc: _hasNonAc,
              onNonAcChanged: (v) => setState(() => _hasNonAc = v),
              sharingTypes: _sharing,
              amenities: _amenities,
              existingImageUrls: _existingImages,
              newImages: _newImages,
              latitude: _lat,
              longitude: _lng,
              onCoordinatesChanged: (lat, lng) => setState(() {
                _lat = lat;
                _lng = lng;
              }),
              onImagesChanged: () => setState(() {}),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Visible to Users'),
              subtitle: const Text('Turn off to temporarily hide this listing'),
              value: _isVisible,
              onChanged: (v) => setState(() => _isVisible = v),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: pgProvider.isLoading ? null : _save,
              icon: pgProvider.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_isEditing ? Icons.save : Icons.publish),
              label: Text(_isEditing ? 'Save Changes' : 'Publish PG'),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
