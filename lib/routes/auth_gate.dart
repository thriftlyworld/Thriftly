import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/auth/screens/login_screen.dart';
import 'package:thriftly/main_screen.dart';
// 1. Change this import to point to your Edit screen
import '../features/home/screens/edit_profile_screen.dart'; 

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF008080))));
        }

        final session = snapshot.data?.session;

        if (session != null) {
          return FutureBuilder<PostgrestMap?>(
            future: supabase
                .from('profiles')
                .select()
                .eq('id', session.user.id)
                .maybeSingle(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF008080))));
              }

              final profile = profileSnapshot.data;

              // 2. Logic: If no username, go to EditProfileScreen with isFirstTime = true
              if (profile == null || profile['username'] == null || (profile['username'] as String).isEmpty) {
                return const EditProfileScreen(isFirstTime: true);
              }

              return const MainScreen();
            },
          );
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}