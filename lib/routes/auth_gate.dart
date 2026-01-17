import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../features/auth/screens/login_screen.dart';
import 'package:thriftly/main_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        // If the connection is still being established, show a loader
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF008080)),
            ),
          );
        }

       
        // Inside your StreamBuilder/Auth Listener
// Change this part in your AuthGate
if (snapshot.hasData && snapshot.data?.session != null) {
  return const MainScreen(); 
} else {
  return const LoginScreen();
}
      },
    );
  }
}