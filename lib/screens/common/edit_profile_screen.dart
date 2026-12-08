import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _college;
  late final TextEditingController _course;
  late final TextEditingController _year;
  late final TextEditingController _company;
  late final TextEditingController _experience;
  late final TextEditingController _rentMin;
  late final TextEditingController _rentMax;

  late String _gender;
  OccupationType? _occupation;
  DateTime? _dob;
  String? _preferredFood;
  bool? _preferredAc;
  late List<String> _preferredSharing;

  bool get _isOwner => widget.user.role == UserRole.owner;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _name = TextEditingController(text: u.name);
    _phone = TextEditingController(text: u.phone);
    _address = TextEditingController(text: u.address);
    _college = TextEditingController(text: u.college ?? '');
    _course = TextEditingController(text: u.course ?? '');
    _year = TextEditingController(text: u.year ?? '');
    _company = TextEditingController(text: u.company ?? '');
    _experience = TextEditingController(text: u.experience ?? '');
    _rentMin = TextEditingController(
        text: u.rentBudgetMin?.toStringAsFixed(0) ?? '');
    _rentMax = TextEditingController(
        text: u.rentBudgetMax?.toStringAsFixed(0) ?? '');

    _gender = AppConstants.genderOptions.contains(u.gender)
        ? u.gender
        : AppConstants.genderOptions.first;
    _occupation = u.occupation ?? OccupationType.student;
    _dob = u.dob;
    _preferredFood = u.preferredFood;
    _preferredAc = u.preferredAc;
    _preferredSharing = List<String>.from(u.preferredSharing ?? []);
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _address,
      _college,
      _course,
      _year,
      _company,
      _experience,
      _rentMin,
      _rentMax,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20),
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year - 16),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final pgProvider = context.read<PgProvider>();

    final updated = widget.user.copyWith(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      dob: _dob,
      gender: _gender,
      occupation: _isOwner ? null : _occupation,
      college: !_isOwner && _occupation == OccupationType.student
          ? _college.text.trim()
          : null,
      course: !_isOwner && _occupation == OccupationType.student
          ? _course.text.trim()
          : null,
      year: !_isOwner && _occupation == OccupationType.student
          ? _year.text.trim()
          : null,
      company: !_isOwner && _occupation == OccupationType.employee
          ? _company.text.trim()
          : null,
      experience: !_isOwner && _occupation == OccupationType.employee
          ? _experience.text.trim()
          : null,
      rentBudgetMin: _isOwner ? null : double.tryParse(_rentMin.text),
      rentBudgetMax: _isOwner ? null : double.tryParse(_rentMax.text),
      preferredGender: _isOwner ? null : _gender,
      preferredAc: _isOwner ? null : _preferredAc,
      preferredFood: _isOwner ? null : _preferredFood,
      clearPreferredFood: !_isOwner && _preferredFood == null,
      preferredSharing: _isOwner ? null : List<String>.from(_preferredSharing),
    );

    final ok = await auth.updateProfile(updated);
    if (!mounted) return;
    if (ok) {
      if (!_isOwner) {
        pgProvider.applyMatchScores(updated);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Failed to update profile')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Full Name', prefixIcon: Icon(Icons.person)),
              validator: Validators.name,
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
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(
                  labelText: 'Address', prefixIcon: Icon(Icons.location_on)),
              validator: (v) => Validators.required(v, 'Address'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Gender'),
              items: AppConstants.genderOptions
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (v) => setState(() => _gender = v!),
            ),
            if (!_isOwner) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDob,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(_dob == null
                    ? 'Select Date of Birth'
                    : 'DOB: ${_dob!.day}/${_dob!.month}/${_dob!.year}'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<OccupationType>(
                initialValue: _occupation,
                decoration: const InputDecoration(labelText: 'Occupation'),
                items: const [
                  DropdownMenuItem(
                      value: OccupationType.student, child: Text('Student')),
                  DropdownMenuItem(
                      value: OccupationType.employee, child: Text('Employee')),
                  DropdownMenuItem(
                      value: OccupationType.other, child: Text('Other')),
                ],
                onChanged: (v) => setState(() => _occupation = v),
              ),
              if (_occupation == OccupationType.student) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _college,
                  decoration:
                      const InputDecoration(labelText: 'College / School'),
                  validator: (v) => Validators.required(v, 'College / School'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _course,
                  decoration: const InputDecoration(labelText: 'Course'),
                  validator: (v) => Validators.required(v, 'Course'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _year,
                  decoration: const InputDecoration(labelText: 'Year'),
                  validator: (v) => Validators.required(v, 'Year'),
                ),
              ],
              if (_occupation == OccupationType.employee) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _company,
                  decoration: const InputDecoration(labelText: 'Company'),
                  validator: (v) => Validators.required(v, 'Company'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _experience,
                  decoration:
                      const InputDecoration(labelText: 'Experience (years)'),
                  validator: (v) => Validators.required(v, 'Experience'),
                ),
              ],
              const SizedBox(height: 20),
              const Text('Match Score Preferences',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rentMin,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Budget Min (₹)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _rentMax,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Budget Max (₹)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: _preferredFood,
                decoration: const InputDecoration(labelText: 'Food Preference'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Any')),
                  ...AppConstants.foodOptions
                      .map((f) => DropdownMenuItem(value: f, child: Text(f))),
                ],
                onChanged: (v) => setState(() => _preferredFood = v),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Prefer AC Room'),
                value: _preferredAc ?? false,
                onChanged: (v) => setState(() => _preferredAc = v),
              ),
              const Text('Preferred Sharing'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: AppConstants.sharingTypes.map((s) {
                  final sel = _preferredSharing.contains(s);
                  return FilterChip(
                    label: Text(s),
                    selected: sel,
                    onSelected: (v) {
                      setState(() {
                        if (v) {
                          _preferredSharing.add(s);
                        } else {
                          _preferredSharing.remove(s);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: auth.isLoading ? null : _save,
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Save Changes'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
