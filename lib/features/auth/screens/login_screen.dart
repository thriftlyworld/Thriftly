import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  // Login Controllers
final _emailCtrl = TextEditingController();
final _passCtrl = TextEditingController();

// Sign Up Controllers (New)
final _signupEmailCtrl = TextEditingController();
final _signupPassCtrl = TextEditingController();
final _whatsappCtrl = TextEditingController();

final _formKey = GlobalKey<FormState>();

  late TabController _tabController; // To track which tab is active
  bool _obscureText = true;
  
  final Color thriftlyTeal = const Color(0xFF008080);
  final Color thriftlyBackground = const Color(0xFF006666);

  @override
  void initState() {
    super.initState();
    // Initialize TabController to listen to tab changes
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {}); // Rebuild UI when tab switches
      }
    });
     _loadSavedCredentials(); // 2. Load details when the app starts
  }
    

    bool _rememberMe = false; // New variable to track the checkbox



  @override
void dispose() {
  _emailCtrl.dispose();
  _passCtrl.dispose();
  _signupEmailCtrl.dispose();
  _signupPassCtrl.dispose();
  _whatsappCtrl.dispose();
  _tabController.dispose();
  super.dispose();
}

  @override
  @override
Widget build(BuildContext context) {
  final auth = context.watch<AuthController>();
  
  // 1. Add this safety check:
  // If the controller isn't ready, show a simple loader 
  // to prevent the "late initialization" crash.
  if (!mounted) return const SizedBox.shrink();

  // 2. Use a local variable that defaults to true if the index can't be read yet
  bool isLogin = true;
  try {
    isLogin = _tabController.index == 0;
  } catch (_) {
    isLogin = true; // Default to Login if controller is in a weird state
  }

    return Scaffold(
      backgroundColor: thriftlyBackground,
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [thriftlyTeal, thriftlyBackground],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 60),
                // --- APP LOGO ---
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Image.asset('assets/images/app_icon.png', height: 100),
                ),
                const SizedBox(height: 16),
                const Text("Thriftly", style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold)),
                const SizedBox(height: 40),

                // --- TAB SELECTOR ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60),
                  child: TabBar(
                    controller: _tabController, // Attach controller
                    indicatorColor: Colors.white,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
                    tabs: const [Tab(text: "LOG IN"), Tab(text: "SIGN UP")],
                  ),
                ),

                // --- AUTH CARD ---
                // --- AUTH CARD ---
Padding(
  padding: const EdgeInsets.all(24.0),
  child: Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Email field switches between _emailCtrl (Login) and _signupEmailCtrl (Signup)
          _customField(
            "Email Address",
            isLogin ? _emailCtrl : _signupEmailCtrl,
            Icons.alternate_email,
            validator: (val) => (val == null || !val.contains('@')) ? "Enter a valid email" : null,
          ),
          const SizedBox(height: 16),
          
          // --- WHATSAPP FIELD (Only shows on Sign Up) ---
          if (!isLogin) ...[
            _customField(
              "WhatsApp Number", 
              _whatsappCtrl, 
              Icons.phone_android,
              validator: (val) => (val == null || val.isEmpty) ? "Required for contact" : null,
            ),
            const SizedBox(height: 16),
          ],

          // Password field switches between _passCtrl (Login) and _signupPassCtrl (Signup)
          _customField(
            "Password",
            isLogin ? _passCtrl : _signupPassCtrl,
            Icons.lock_outline,
            isPassword: true,
            validator: (val) => (val == null || val.length < 6) ? "Minimum 6 characters" : null,
          ),
          
          if (isLogin)
            TextButton(
              onPressed: () => _showForgotPasswordDialog(auth),
              child: const Text(
                "Forgot Password?", 
                style: TextStyle(color: Colors.white70)
              ),
            ),
            
            Row(
  children: [
    Checkbox(
      value: _rememberMe,
      activeColor: thriftlyTeal,
      onChanged: (val) => setState(() => _rememberMe = val!),
    ),
    const Text("Remember Me", style: TextStyle(color: Colors.white70)),
    const Spacer(),
    
  ],
), 
          const SizedBox(height: 16),
          _primaryButton(auth, isLogin ? "Welcome Back" : "Create Account", isLogin),
        ],
      ),
    ),
  ),
),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- UPDATED PRIMARY BUTTON ---
  Widget _primaryButton(AuthController auth, String label, bool isLogin) {
    return ElevatedButton(
      onPressed: auth.isLoading ? null : () {
        if (_formKey.currentState!.validate()) {
          isLogin ? _handleLogin(auth) : _handleSignup(auth);
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: thriftlyTeal,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: auth.isLoading
          ? CircularProgressIndicator(color: thriftlyTeal)
          : Text(label, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  // --- SIGNUP HANDLER ---
  Future<void> _handleSignup(AuthController auth) async {
  try {
    await auth.signUpWithEmail(
      email: _signupEmailCtrl.text.trim(), // Use signup controller
      password: _signupPassCtrl.text,       // Use signup controller
      whatsapp: _whatsappCtrl.text.trim(),
    );
    _showStatus("Success! Check your email.");
  } catch (e) {
    _showStatus(e.toString(), isError: true);
  }
}
 Widget _customField(
  String label, 
  TextEditingController ctrl, 
  IconData icon, {
  bool isPassword = false,
  String? Function(String?)? validator,
 }) {
  return TextFormField(
    controller: ctrl,
    validator: validator,
    obscureText: isPassword ? _obscureText : false,
    // --- FIX: Change text color to dark grey/teal so it's visible ---
    style: const TextStyle(color: Colors.black87), 
    decoration: InputDecoration(
      hintText: label,
      // --- FIX: Change hint color to a subtle grey ---
      hintStyle: const TextStyle(color: Colors.black38),
      prefixIcon: Icon(icon, color: const Color(0xFF008080), size: 20),
      suffixIcon: isPassword
          ? IconButton(
              icon: Icon(
                _obscureText ? Icons.visibility_off : Icons.visibility,
                color: Colors.black38,
              ),
              onPressed: () => setState(() => _obscureText = !_obscureText),
            )
          : null,
      filled: true,
      fillColor: Colors.white, // Solid white background like the image
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      // Style for validation error text
      errorStyle: const TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.bold),
    ),
  );
 }


   
   void _showForgotPasswordDialog(AuthController auth) {
  final resetEmailCtrl = TextEditingController();
  final dialogFormKey = GlobalKey<FormState>();

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: const Color(0xFF006666), // Match your dark teal
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          "Reset Password",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Form(
          key: dialogFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Enter your email and we'll send you a link to get back into your account.",
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 20),
              // Reusing your custom field style but with darker text
              TextFormField(
                controller: resetEmailCtrl,
                style: const TextStyle(color: Colors.black87),
                validator: (val) => (val == null || !val.contains('@')) ? "Enter a valid email" : null,
                decoration: InputDecoration(
                  hintText: "Email Address",
                  fillColor: Colors.white,
                  filled: true,
                  prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF008080)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF008080),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              if (dialogFormKey.currentState!.validate()) {
                try {
                  await auth.sendPasswordReset(resetEmailCtrl.text.trim());
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  _showStatus("Reset link sent! Check your inbox.");
                } catch (e) {
                  _showStatus(e.toString(), isError: true);
                }
              }
            },
            child: const Text("Send Link"),
          ),
        ],
      );
    },
  );
}

 Future<void> _handleLogin(AuthController auth) async {
  try {
    await auth.signInWithEmail(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    );
    
    // SAVE HERE ON SUCCESS
    await _saveCredentials(); 
    
  } catch (e) {
    if (!mounted) return;
    _showStatus(e.toString(), isError: true);
  }
}
void _showStatus(String message, {bool isError = false}) {
  if (!mounted) return; // Safety check
  
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : const Color(0xFF008080),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 3),
    ),
  );
}

  Future<void> _loadSavedCredentials() async {
  final prefs = await SharedPreferences.getInstance();
  setState(() {
    _emailCtrl.text = prefs.getString('saved_email') ?? '';
    _passCtrl.text = prefs.getString('saved_password') ?? '';
    _rememberMe = prefs.getBool('remember_me') ?? false;
  });
}

   Future<void> _saveCredentials() async {
  final prefs = await SharedPreferences.getInstance();
  if (_rememberMe) {
    await prefs.setString('saved_email', _emailCtrl.text);
    await prefs.setString('saved_password', _passCtrl.text);
    await prefs.setBool('remember_me', true);
  } else {
    // If unchecked, clear the storage
    await prefs.remove('saved_email');
    await prefs.remove('saved_password');
    await prefs.setBool('remember_me', false);
  }
}

}