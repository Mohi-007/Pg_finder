import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/constants.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.user;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not logged in')));
    }

    final isOwner = user.role == UserRole.owner;
    final avatarAsset = isOwner
        ? AppAssets.ownerIllustration
        : AppAssets.studentIllustration;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditProfileScreen(user: user),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(44),
              child: Image.asset(
                avatarAsset,
                width: 88,
                height: 88,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => CircleAvatar(
                  radius: 44,
                  backgroundColor: AppTheme.subtleSurface(context),
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 32,
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            user.email,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.secondaryText(context)),
          ),
          const SizedBox(height: 8),
          Center(
            child: Chip(
              label: Text(isOwner ? 'PG Owner' : 'PG Seeker'),
              backgroundColor: AppTheme.subtleSurface(context),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => EditProfileScreen(user: user),
              ),
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Profile & Preferences'),
          ),
          const Divider(height: 30),
          _tile(context, Icons.phone_outlined, 'Phone', user.phone),
          _tile(context, Icons.location_on_outlined, 'Address', user.address),
          if (user.dob != null)
            _tile(context, Icons.cake_outlined, 'Date of Birth',
                DateFormat('dd MMM yyyy').format(user.dob!)),
          if (user.gender.isNotEmpty)
            _tile(context, Icons.person_outline, 'Gender', user.gender),
          if (!isOwner && user.occupation != null)
            _tile(context, Icons.work_outline, 'Occupation',
                user.occupation!.name.toUpperCase()),
          if (!isOwner && user.occupation == OccupationType.student) ...[
            if (user.college != null && user.college!.isNotEmpty)
              _tile(context, Icons.school_outlined, 'College / School',
                  user.college!),
            if (user.course != null && user.course!.isNotEmpty)
              _tile(context, Icons.menu_book_outlined, 'Course', user.course!),
            if (user.year != null && user.year!.isNotEmpty)
              _tile(context, Icons.calendar_today_outlined, 'Year', user.year!),
          ],
          if (!isOwner && user.occupation == OccupationType.employee) ...[
            if (user.company != null && user.company!.isNotEmpty)
              _tile(context, Icons.business_outlined, 'Company', user.company!),
            if (user.experience != null && user.experience!.isNotEmpty)
              _tile(context, Icons.timeline_outlined, 'Experience',
                  '${user.experience!} yrs'),
          ],
          if (!isOwner &&
              (user.rentBudgetMin != null || user.rentBudgetMax != null))
            _tile(
              context,
              Icons.currency_rupee,
              'Match Score Budget',
              '₹${(user.rentBudgetMin ?? 0).toStringAsFixed(0)} - ₹${(user.rentBudgetMax ?? 0).toStringAsFixed(0)}',
            ),
          const Divider(height: 30),
          SwitchListTile(
            title: const Text('Dark Mode'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: theme.isDark,
            onChanged: (val) async {
              await theme.setDark(val);
              await auth.updateProfile(user.copyWith(isDarkMode: val));
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to log out?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.error),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await auth.logout();
              }
            },
            icon: const Icon(Icons.logout, color: AppTheme.error),
            label: const Text('Logout',
                style: TextStyle(color: AppTheme.error)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.error),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _tile(
      BuildContext context, IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryBlue),
      title: Text(
        label,
        style: TextStyle(fontSize: 12, color: AppTheme.secondaryText(context)),
      ),
      subtitle: Text(value, style: const TextStyle(fontSize: 15)),
    );
  }
}
