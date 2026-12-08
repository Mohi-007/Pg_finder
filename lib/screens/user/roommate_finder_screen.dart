import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';

class RoommateFinderScreen extends StatefulWidget {
  const RoommateFinderScreen({super.key});

  @override
  State<RoommateFinderScreen> createState() => _RoommateFinderScreenState();
}

class _RoommateFinderScreenState extends State<RoommateFinderScreen> {
  final _areaController = TextEditingController();
  bool _sharePhone = false;
  bool _saving = false;

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _publish(UserModel user) async {
    if (_areaController.text.trim().isEmpty || !_sharePhone) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Enter an area and explicitly consent to share contact.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('roommateProfiles')
          .doc(user.uid)
          .set({
        'displayName': user.name,
        'area': _areaController.text.trim(),
        'gender': user.gender,
        'occupation': user.occupation?.name ?? 'other',
        'budgetMin': user.rentBudgetMin,
        'budgetMax': user.rentBudgetMax,
        'phone': user.phone,
        'contactConsent': true,
        'isVisible': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your profile is now visible.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not publish profile: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove(String uid) async {
    try {
      await FirebaseFirestore.instance
          .collection('roommateProfiles')
          .doc(uid)
          .delete();
      if (mounted) {
        _areaController.clear();
        setState(() => _sharePhone = false);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not remove profile: $error')),
        );
      }
    }
  }

  int _matchScore(Map<String, dynamic> profile, UserModel user) {
    var score = 0;
    final area = (profile['area'] as String? ?? '').toLowerCase();
    final userArea = user.address.toLowerCase();
    if (area.isNotEmpty &&
        userArea.isNotEmpty &&
        (area.contains(userArea) || userArea.contains(area))) {
      score += 50;
    }
    final min = (profile['budgetMin'] as num?)?.toDouble();
    final max = (profile['budgetMax'] as num?)?.toDouble();
    final userMin = user.rentBudgetMin;
    final userMax = user.rentBudgetMax;
    if (min != null && max != null && userMin != null && userMax != null) {
      if (min <= userMax && max >= userMin) score += 50;
    }
    return score;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Sign in to find roommates.')),
      );
    }
    if (!AppEnv.isFirebaseReady) {
      return Scaffold(
        appBar: AppBar(title: const Text('Find Roommates')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Roommate discovery needs a Firebase connection. Your profile is not published in offline demo mode.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final profiles = FirebaseFirestore.instance
        .collection('roommateProfiles')
        .where('isVisible', isEqualTo: true);

    return Scaffold(
      appBar: AppBar(title: const Text('Find Roommates')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: profiles.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load roommate profiles.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allProfiles = snapshot.data!.docs;
          final ownProfiles =
              allProfiles.where((doc) => doc.id == user.uid).toList();
          final hasOwnProfile = ownProfiles.isNotEmpty;
          if (hasOwnProfile && _areaController.text.isEmpty) {
            final own = ownProfiles.first.data();
            _areaController.text = own['area'] as String? ?? '';
            _sharePhone = (own['phone'] as String? ?? '').isNotEmpty;
          }
          final docs = allProfiles.where((doc) => doc.id != user.uid).toList()
            ..sort((a, b) => _matchScore(b.data(), user)
                .compareTo(_matchScore(a.data(), user)));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Opt in to appear',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Only the details below are shared with signed-in users. You can remove your profile at any time.',
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _areaController,
                        decoration: const InputDecoration(
                          labelText: 'Preferred area',
                          hintText: 'e.g. Pallavaram',
                        ),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _sharePhone,
                        onChanged: (value) =>
                            setState(() => _sharePhone = value ?? false),
                        title: const Text('I agree to share my phone number'),
                      ),
                      if (hasOwnProfile)
                        TextButton(
                          onPressed: _saving ? null : () => _remove(user.uid),
                          child: const Text('Remove my profile'),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _saving ? null : () => _publish(user),
                          child: Text(
                            _saving ? 'Saving...' : 'Publish my profile',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Roommate profiles (${docs.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (docs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No opted-in profiles yet.'),
                ),
              ...docs.map((doc) {
                final profile = doc.data();
                final name = profile['displayName'] as String? ?? '';
                final min = (profile['budgetMin'] as num?)?.toDouble();
                final max = (profile['budgetMax'] as num?)?.toDouble();
                final budget = min == null || max == null
                    ? 'Budget not set'
                    : '₹${min.toStringAsFixed(0)} - ₹${max.toStringAsFixed(0)}/mo';
                final phone = profile['phone'] as String? ?? '';
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (name.isNotEmpty ? name.substring(0, 1) : '?')
                            .toUpperCase(),
                      ),
                    ),
                    title: Text(name.isNotEmpty ? name : 'Roommate'),
                    subtitle: Text(
                      '${profile['area'] ?? 'Area not set'} • $budget\n'
                      '${_matchScore(profile, user)}% preference match',
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Contact by phone',
                      icon: const Icon(Icons.call_outlined),
                      onPressed: phone.isEmpty
                          ? null
                          : () async {
                              final uri = Uri(scheme: 'tel', path: phone);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri);
                              } else if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not open phone app.'),
                                  ),
                                );
                              }
                            },
                      onLongPress: phone.isEmpty
                          ? null
                          : () async {
                              await Clipboard.setData(
                                ClipboardData(text: phone),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Phone copied.')),
                                );
                              }
                            },
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
