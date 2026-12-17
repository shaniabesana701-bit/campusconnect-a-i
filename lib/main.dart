import 'package:flutter/material.dart';

import 'models/announcement.dart';
import 'screens/login_screen.dart';
import 'screens/events_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/notifications_screen.dart';
import 'services/supabase_config.dart';
import 'services/supabase_data_service.dart';
import 'screens/splash_screen.dart';
import 'screens/register_screen.dart';
import 'screens/profile_screen.dart';
import 'services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/students_screen.dart';
import 'screens/student_form_screen.dart';
import 'screens/announcement_form_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const ProviderScope(child: CampusConnectApp()));
}

class CampusConnectApp extends StatelessWidget {
  const CampusConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusConnect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      initialRoute: '/splash',
      routes: {
        '/': (context) => const HomeScreen(),
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),

        '/events': (context) => const EventsScreen(),
        '/schedule': (context) => const ScheduleScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/register': (context) => const RegisterScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/students': (context) => const StudentsScreen(),
        '/student-form': (context) => const StudentFormScreen(),
      },
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Announcement> announcements = [];
  bool isLoading = true;
  String? errorMessage;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    loadAnnouncements();
    _loadAdminPermission();
  }

  Future<void> _loadAdminPermission() async {
    try {
      final profile = await AuthService().getMe();
      if (!mounted) return;

      setState(() {
        _isAdmin = profile['role'] == 'admin';
      });
    } catch (e) {
      debugPrint('Could not check admin permission: $e');
    }
  }

  Future<void> _createAnnouncement() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AnnouncementFormScreen()),
    );
    if (!mounted) return;
    if (created == true) await loadAnnouncements();
  }

  Future<void> loadAnnouncements() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final data = await SupabaseDataService().getAnnouncements();

      if (!mounted) return;

      setState(() {
        announcements = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CampusConnect'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: loadAnnouncements,
            tooltip: 'Refresh announcements',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService().logout();

              if (!context.mounted) return;

              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.deepPurple),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  'CampusConnect Menu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.announcement),
              title: const Text('Announcements'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: const Text('Events'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/events');
              },
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: const Text('Class Schedule'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/schedule');
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications),
              title: const Text('Notifications'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/notifications');
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('My Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/profile');
              },
            ),
            if (_isAdmin)
              ListTile(
                leading: const Icon(Icons.people),
                title: const Text('Students'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/students');
                },
              ),
          ],
        ),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton.extended(
              onPressed: _createAnnouncement,
              icon: const Icon(Icons.add),
              label: const Text('Announcement'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: loadAnnouncements,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? ListView(
                children: [
                  const SizedBox(height: 150),
                  Center(child: Text('Error: $errorMessage')),
                  Center(
                    child: TextButton(
                      onPressed: loadAnnouncements,
                      child: const Text('Try Again'),
                    ),
                  ),
                ],
              )
            : announcements.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 150),
                  Center(child: Text('No announcements available.')),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: announcements.length,
                itemBuilder: (context, index) {
                  final announcement = announcements[index];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  announcement.category,
                                  style: const TextStyle(
                                    color: Colors.deepPurple,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (announcement.isPinned)
                                const Icon(
                                  Icons.push_pin,
                                  color: Colors.deepPurple,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            announcement.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(announcement.body),
                          const SizedBox(height: 12),
                          Text(
                            'Posted by: ${announcement.user?.name ?? 'Unknown'}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          if (announcement.createdAt != null)
                            Text(
                              'Date: ${announcement.createdAt!.toLocal().toString().split('.')[0]}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
