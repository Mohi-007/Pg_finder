import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/pg_provider.dart';
import 'providers/favourite_provider.dart';
import 'providers/theme_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/user/user_shell.dart';
import 'screens/owner/owner_shell.dart';
import 'models/user_model.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (defaultTargetPlatform == TargetPlatform.android) {
      await Firebase.initializeApp();
    } else {
      final opts = DefaultFirebaseOptions.currentPlatform;
      if (!opts.apiKey.startsWith('YOUR_')) {
        await Firebase.initializeApp(options: opts);
      }
    }
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }
  try {
    await NotificationService().init();
  } catch (e) {
    debugPrint('Notification init skipped: $e');
  }
  runApp(const PgFinderApp());
}

class PgFinderApp extends StatelessWidget {
  const PgFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PgProvider()),
        ChangeNotifierProvider(create: (_) => FavouriteProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: AppConstants.appName,
            navigatorKey: NotificationService.navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: theme.themeMode,
            home: const AuthWrapper(),
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  String? _loadedFavUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService().flushPendingNavigation();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isLoading && auth.user == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading PG Finder...'),
            ],
          ),
        ),
      );
    }

    if (!auth.isLoggedIn) {
      if (_loadedFavUid != null) {
        _loadedFavUid = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.read<FavouriteProvider>().clear();
        });
      }
      return const LoginScreen();
    }

    final user = auth.user!;
    if (user.role == UserRole.user && _loadedFavUid != user.uid) {
      _loadedFavUid = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<FavouriteProvider>().load(user.uid);
      });
    }

    if (user.role == UserRole.owner) {
      return const OwnerShell();
    }
    return const UserShell();
  }
}
