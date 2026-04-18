import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(
  debugShowCheckedModeBanner: false,
  home: AuthCheck(),
));

class AuthCheck extends StatefulWidget {
  const AuthCheck({super.key});
  @override
  State<AuthCheck> createState() => _AuthCheckState();
}

class _AuthCheckState extends State<AuthCheck> {
  bool isLogged = false;

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => isLogged = prefs.getBool('isLoggedIn') ?? false);
  }

  @override
  Widget build(BuildContext context) {
    return isLogged ? const ScannerPage() : const LoginPage();
  }
}

// --- ২. লগইন পেজ ---
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final emailController = TextEditingController();
    final passController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            TextField(controller: emailController, decoration: const InputDecoration(hintText: "Email")),
            TextField(controller: passController, decoration: const InputDecoration(hintText: "Password"), obscureText: true),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                if (emailController.text == prefs.getString('mail') && passController.text == prefs.getString('pass')) {
                  await prefs.setBool('isLoggedIn', true);
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ScannerPage()));
                }
              },
              child: const Text("Login"),
            ),
            TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegPage())), child: const Text("Register"))
          ],
        ),
      ),
    );
  }
}

// --- ৩. রেজিস্ট্রেশন পেজ ---
class RegPage extends StatelessWidget {
  const RegPage({super.key});
  @override
  Widget build(BuildContext context) {
    final e = TextEditingController();
    final p = TextEditingController();
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            TextField(controller: e, decoration: const InputDecoration(hintText: "Email")),
            TextField(controller: p, decoration: const InputDecoration(hintText: "Password")),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('mail', e.text);
              await prefs.setString('pass', p.text);
              Navigator.pop(context);
            }, child: const Text("Save Account"))
          ],
        ),
      ),
    );
  }
}


class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});
  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  String info = "No Scan Result";
  bool loading = false;

  Future<void> startScan() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (img == null) return;

    setState(() { loading = true; info = "Analyzing..."; });

    try {
      final res = await http.post(
        Uri.parse("https://openrouter.ai/api/v1/chat/completions"),
        headers: {
          "Authorization": "Bearer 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",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "openai/gpt-3.5-turbo",
          "messages": [
            {
              "role": "system",
              "content": "You are a Food Safety Expert. Provide a concise analysis of ingredients based on WHO standards."
            },
            {
              "role": "user",
              "content": """Analyze these ingredients: Sugar, Sodium, Artificial Color, and MSG.
              
              Follow this structure:
              
               1. **Overall Analysis (সামগ্রিক বিশ্লেষণ)**: Briefly explain the combined health impact of these ingredients in English and then in Bengali.
2. **Combined SafeScore (নিরাপত্তা স্কোর)**: Give a single score out of 10 for the overall food. (Example: 4/10).
              3. **Final Verdict (The Most Important)**: Clearly state in English and Bengali if this food is "SAFE TO EAT" or "SHOULD BE AVOIDED".
              4. **Reason**: A one-sentence explanation in both languages.
              
              Do not provide separate alerts for each ingredient. Provide one final suggestion at the end. Clearly state in English and Bengali"""
            }
          ]
        }),
      );
      final data = jsonDecode(res.body);
      setState(() => info = data["choices"][0]["message"]["content"]);
    } catch (e) {
      setState(() => info = "Error! Connection Failed.");
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Food Scanner"),
        actions: [
          IconButton(onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('isLoggedIn', false);
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
          }, icon: const Icon(Icons.logout))
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        // --- এই অংশটুকু পরিবর্তন করা হয়েছে ---
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    loading
                        ? const Center(child: CircularProgressIndicator())
                        : Text(info, style: const TextStyle(fontSize: 16)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : startScan,
                child: const Text("Scan Image"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
