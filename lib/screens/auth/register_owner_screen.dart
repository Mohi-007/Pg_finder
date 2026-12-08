import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/pg_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../../widgets/pg_form_fields.dart';

class RegisterOwnerScreen extends StatefulWidget {
  const RegisterOwnerScreen({super.key});

  @override
  State<RegisterOwnerScreen> createState() => _RegisterOwnerScreenState();
}

class _RegisterOwnerScreenState extends State<RegisterOwnerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _pgName = TextEditingController();
  final _rentMin = TextEditingController();
  final _rentMax = TextEditingController();
  final _description = TextEditingController();

  String _gender = 'Male';
  String _pgGender = 'Boys';
  String _food = 'Both';
  bool _hasAc = true;
  bool _hasNonAc = true;
  final List<String> _sharing = [];
  final List<String> _amenities = [];
  final List<String> _sampleUrls = [];
  final List<File> _images = [];
  double? _lat;
  double? _lng;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _address,
      _password,
      _confirm,
      _pgName,
      _rentMin,
      _rentMax,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_lat == null || _lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set map coordinates for your PG')),
      );
      return;
    }
    if (_sharing.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one sharing type')),
      );
      return;
    }
    if (_images.isEmpty && _sampleUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one PG photo')),
      );
      return;
    }

    final profile = UserModel(
      uid: '',
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      gender: _gender,
      role: UserRole.owner,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final auth = context.read<AuthProvider>();
    final pgProvider = context.read<PgProvider>();
    final ok = await auth.register(
      email: _email.text.trim(),
      password: _password.text,
      profile: profile,
    );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Registration failed')),
      );
      return;
    }

    final pg = PgModel(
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
      genderCategory: _pgGender,
      sharingTypes: List<String>.from(_sharing),
      hasAc: _hasAc,
      hasNonAc: _hasNonAc,
      foodPreference: _food,
      amenities: List<String>.from(_amenities),
      imageUrls: List<String>.from(_sampleUrls),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      description: _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
    );

    final pgId = await pgProvider.createPg(pg, _images);
    if (!mounted) return;
    if (pgId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PG published successfully!')),
      );
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pgProvider.error ?? 'Failed to create PG')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Owner Registration')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Owner Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Owner Full Name', prefixIcon: Icon(Icons.person)),
              validator: Validators.name,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.email)),
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: '10-digit Phone', prefixIcon: Icon(Icons.phone)),
              validator: Validators.phone,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Owner Gender'),
              items: AppConstants.genderOptions
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _gender = v!),
            ),
            const SizedBox(height: 22),
            const Text('PG Listing Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            PgFormSection(
              pgNameCtrl: _pgName,
              phoneCtrl: _phone,
              emailCtrl: _email,
              addressCtrl: _address,
              rentMinCtrl: _rentMin,
              rentMaxCtrl: _rentMax,
              descriptionCtrl: _description,
              genderCategory: _pgGender,
              onGenderChanged: (v) => setState(() => _pgGender = v),
              foodPreference: _food,
              onFoodChanged: (v) => setState(() => _food = v),
              hasAc: _hasAc,
              onAcChanged: (v) => setState(() => _hasAc = v),
              hasNonAc: _hasNonAc,
              onNonAcChanged: (v) => setState(() => _hasNonAc = v),
              sharingTypes: _sharing,
              amenities: _amenities,
              existingImageUrls: _sampleUrls,
              newImages: _images,
              latitude: _lat,
              longitude: _lng,
              onCoordinatesChanged: (lat, lng) => setState(() {
                _lat = lat;
                _lng = lng;
              }),
              onImagesChanged: () => setState(() {}),
              showContactFields: false,
            ),
            const SizedBox(height: 20),
            const Text('Account Security',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password', prefixIcon: Icon(Icons.lock)),
              validator: Validators.password,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                  prefixIcon: Icon(Icons.lock_outline)),
              validator: (v) =>
                  Validators.confirmPassword(v, _password.text),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: auth.isLoading ? null : _submit,
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Register & Publish PG'),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
