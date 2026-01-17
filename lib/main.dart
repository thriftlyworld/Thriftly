import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/controllers/auth_controller.dart';
import 'routes/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://vukgiqvrtndjujpvpbrq.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InZ1a2dpcXZydG5kanVqcHZwYnJxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc2ODMxNjAsImV4cCI6MjA4MzI1OTE2MH0.CtL_TjgCPLHEquzOhiT3GPsc07JxAEM2JzrlF825ga4', // Keep your key here
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );

  runApp(const ThriftlyApp());
}

class ThriftlyApp extends StatelessWidget {
  const ThriftlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController(),
        ),
      ],
      child: MaterialApp(
        title: 'Thriftly',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          // Updated to match the new Teal branding
          colorSchemeSeed: const Color(0xFF008080), 
          brightness: Brightness.light,
        ),
        home: const AuthGate(),
      ),
    );
  }
}