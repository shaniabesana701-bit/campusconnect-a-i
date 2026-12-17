import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    debugPrint(
      'SPLASH CHECK: Token exists = ${token != null && token.isNotEmpty}',
    );

    // No token: go to login.
    if (token == null || token.isEmpty) {
      _goTo('/login');
      return;
    }

    // Token exists: verify it with Laravel.
    try {
      await AuthService().getMe();
      debugPrint('SPLASH CHECK: Token accepted by Laravel');
      _goTo('/home');
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        debugPrint('SPLASH CHECK: Token rejected (401)');
        await AuthService().clearAuthData();
        _goTo('/login');
      } else {
        if (mounted) {
          setState(() {
            _error = 'Cannot connect to server. Please try again.';
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  void _goTo(String route) {
    if (!mounted) return;

    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school, size: 80, color: Colors.deepPurple),
            const SizedBox(height: 16),
            const Text(
              'CampusConnect',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 48),

            if (_error == null)
              const CircularProgressIndicator()
            else ...[
              Text(
                _error!,
                style: const TextStyle(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _error = null;
                  });
                  _checkAuthStatus();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
