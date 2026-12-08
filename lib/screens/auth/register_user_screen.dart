import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';

class RegisterUserScreen extends StatefulWidget {
  const RegisterUserScreen({super.key});

  @override
  State<RegisterUserScreen> createState() => _RegisterUserScreenState();
}

class _RegisterUserScreenState extends State<RegisterUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _college = TextEditingController();
  final _course = TextEditingController();
  final _year = TextEditingController();
  final _experience = TextEditingController();
  final _company = TextEditingController();
  final _rentMin = TextEditingController(text: '6000');
  final _rentMax = TextEditingController(text: '14000');

  String _gender = 'Male';
  OccupationType _occupation = OccupationType.student;
  DateTime? _dob;
  String? _preferredFood;
  bool? _preferredAc;
  final List<String> _preferredSharing = [];

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _address,
      _password,
      _confirm,
      _college,
      _course,
      _year,
      _experience,
      _company,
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
      initialDate: DateTime(now.year - 20),
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year - 16),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your Date of Birth')),
      );
      return;
    }

    final profile = UserModel(
      uid: '',
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      dob: _dob,
      gender: _gender,
      role: UserRole.user,
      occupation: _occupation,
      college:
          _occupation == OccupationType.student ? _college.text.trim() : null,
      course:
          _occupation == OccupationType.student ? _course.text.trim() : null,
      year: _occupation == OccupationType.student ? _year.text.trim() : null,
      experience: _occupation == OccupationType.employee
          ? _experience.text.trim()
          : null,
      company:
          _occupation == OccupationType.employee ? _company.text.trim() : null,
      rentBudgetMin: double.tryParse(_rentMin.text),
      rentBudgetMax: double.tryParse(_rentMax.text),
      preferredGender: _gender,
      preferredAc: _preferredAc,
      preferredFood: _preferredFood,
      preferredSharing:
          _preferredSharing.isEmpty ? null : List<String>.from(_preferredSharing),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      email: _email.text.trim(),
      password: _password.text,
      profile: profile,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Registration failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('User Registration')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Personal Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: 'Full Name', prefixIcon: Icon(Icons.person)),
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
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(
                  labelText: 'Address', prefixIcon: Icon(Icons.location_on)),
              validator: (v) => Validators.required(v, 'Address'),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickDob,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(_dob == null
                  ? 'Select Date of Birth'
                  : 'DOB: ${_dob!.day}/${_dob!.month}/${_dob!.year}'),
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
              onChanged: (v) => setState(() => _occupation = v!),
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
            const Text('PG Preferences (for Match Score)',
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
                final selected = _preferredSharing.contains(s);
                return FilterChip(
                  label: Text(s),
                  selected: selected,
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
                  : const Text('Register as User'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
