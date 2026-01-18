import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:country_picker/country_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/auth_controller.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  // --- CONTROLLERS ---
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _signupEmailCtrl = TextEditingController();
  final _signupPassCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  late TabController _tabController;

  // --- STATE VARIABLES ---
  bool _obscureText = true;
  bool _rememberMe = false;

  Country _selectedCountry = Country(
    phoneCode: "233",
    countryCode: "GH",
    e164Sc: 0,
    geographic: true,
    level: 1,
    name: "Ghana",
    example: "Ghana",
    displayName: "Ghana",
    displayNameNoCountryCode: "Ghana",
    e164Key: "",
  );

  final Color thriftlyTeal = const Color(0xFF008080);
  final Color thriftlyBackground = const Color(0xFF006666);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    _loadSavedCredentials();
  }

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
  Widget build(BuildContext context) {
    bool isLogin = _tabController.index == 0;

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
                  child: Image.asset('assets/images/app_icon.png', height: 100, errorBuilder: (c, e, s) => const Icon(Icons.shopping_bag, size: 100, color: Colors.white)),
                ),
                const SizedBox(height: 16),
                const Text("Thriftly",
                    style: TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.bold)),
                const SizedBox(height: 40),

                // --- TAB SELECTOR ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: Colors.white,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
                    tabs: const [Tab(text: "LOG IN"), Tab(text: "SIGN UP")],
                  ),
                ),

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
                          _customField(
                            "Email Address",
                            isLogin ? _emailCtrl : _signupEmailCtrl,
                            Icons.alternate_email,
                            type: TextInputType.emailAddress,
                            validator: (val) => (val == null || !val.contains('@')) ? "Enter a valid email" : null,
                          ),
                          const SizedBox(height: 16),

                          if (!isLogin) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  onTap: () => _pickCountry(),
                                  child: Container(
                                    height: 58,
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                                    child: Center(
                                      child: Text(
                                        "${_selectedCountry.flagEmoji} +${_selectedCountry.phoneCode}",
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _customField(
                                    "WhatsApp",
                                    _whatsappCtrl,
                                    Icons.phone_android,
                                    type: TextInputType.phone,
                                    validator: (val) => (val == null || val.isEmpty) ? "Required" : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],

                          _customField(
                            "Password",
                            isLogin ? _passCtrl : _signupPassCtrl,
                            Icons.lock_outline,
                            isPassword: true,
                            validator: (val) => (val == null || val.length < 6) ? "Minimum 6 characters" : null,
                          ),

                          if (isLogin) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton(
                                onPressed: () => _showForgotPasswordDialog(),
                                child: const Text("Forgot Password?", style: TextStyle(color: Colors.white70)),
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
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Optimized Button using Consumer
                          Consumer<AuthController>(
                            builder: (context, auth, _) {
                              return _primaryButton(auth, isLogin ? "Welcome Back" : "Create Account", isLogin);
                            },
                          ),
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

  // --- WIDGETS ---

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

  Widget _customField(String label, TextEditingController ctrl, IconData icon, {bool isPassword = false, TextInputType? type, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      validator: validator,
      keyboardType: type,
      obscureText: isPassword ? _obscureText : false,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(color: Colors.black38),
        prefixIcon: Icon(icon, color: thriftlyTeal, size: 20),
        suffixIcon: isPassword ? IconButton(
          icon: Icon(_obscureText ? Icons.visibility_off : Icons.visibility, color: Colors.black38),
          onPressed: () => setState(() => _obscureText = !_obscureText),
        ) : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        errorStyle: const TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.bold),
      ),
    );
  }

  // --- LOGIC ---

  void _pickCountry() {
    showCountryPicker(
      context: context,
      showPhoneCode: true,
      onSelect: (Country country) => setState(() => _selectedCountry = country),
      countryListTheme: CountryListThemeData(borderRadius: BorderRadius.circular(20)),
    );
  }

  Future<void> _handleSignup(AuthController auth) async {
  try {
    // 1. Sanitize phone
    String phone = _whatsappCtrl.text.trim();
    if (phone.startsWith('0')) phone = phone.substring(1);
    
    // 2. Create the full string
    String fullPhone = "+${_selectedCountry.phoneCode}$phone"; 

    // 3. PASS fullPhone HERE (Previously you might have had the logic inside the call)
    await auth.signUpWithEmail(
      email: _signupEmailCtrl.text.trim(),
      password: _signupPassCtrl.text,
      whatsapp: fullPhone, // <--- Use the variable here
      data: {'location': _selectedCountry.name}, 
    );
    
    _showStatus("Success! Check your email.");
  } catch (e) {
    _showStatus(e.toString(), isError: true);
  }
}

  Future<void> _handleLogin(AuthController auth) async {
    try {
      await auth.signInWithEmail(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      await _saveCredentials();
    } catch (e) {
      _showStatus(e.toString(), isError: true);
    }
  }

  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController();
    final auth = context.read<AuthController>();

    showDialog(
      context: context,
      builder: (dialogContext) { // We name this dialogContext to be specific
        return AlertDialog(
          backgroundColor: const Color(0xFF006666),
          title: const Text("Reset Password", style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: resetEmailCtrl,
            style: const TextStyle(color: Colors.black87),
            decoration: const InputDecoration(
              hintText: "Email Address",
              fillColor: Colors.white,
              filled: true,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel", style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              onPressed: () async {
                final email = resetEmailCtrl.text.trim();
                if (email.isEmpty) return;

                try {
                  await auth.sendPasswordReset(email);

                  // 1. Check if the dialog is still visible (mounted)
                  if (!dialogContext.mounted) return;

                  // 2. Use the dialog's specific context to pop
                  Navigator.of(dialogContext).pop();
                  
                  _showStatus("Reset link sent!");
                } catch (e) {
                  _showStatus(e.toString(), isError: true);
                }
              },
              child: const Text("Send"),
            ),
          ],
        );
      },
    );
  }

  void _showStatus(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.redAccent : thriftlyTeal,
      behavior: SnackBarBehavior.floating,
    ));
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
      await prefs.clear();
    }
  }
}