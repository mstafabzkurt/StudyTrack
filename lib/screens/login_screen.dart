import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // Servis
  final _authService = AuthService();

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school_rounded, size: 100, color: Colors.deepPurple),
              const SizedBox(height: 20),
              const Text(
                "StudyTrack",
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
              const Text(
                "Derslerine Odaklan!",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 40),

              // E-POSTA ALANI
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: "Email Adresi",
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // ŞİFRE ALANI
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Şifre",
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              
              const SizedBox(height: 10),

              // ŞİFREMİ UNUTTUM
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    _showForgotPasswordDialog(context);
                  },
                  child: const Text(
                    "Şifremi Unuttum?",
                    style: TextStyle(
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 20),

              // GİRİŞ YAP BUTONU
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () async {
                    // Boş mu kontrolÜ
                    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Email ve şifre girmelisin!")),
                      );
                      return;
                    }
                    
                    setState(() {
                      _isLoading = true;
                    });

                    // GİRİŞ  
                    final error = await _authService.signIn(
                      email: _emailController.text.trim(),
                      password: _passwordController.text.trim(),
                    );

                    setState(() {
                      _isLoading = false;
                    });

                    // Sonuç kontrolü
                    if (error == null) {
                      if (context.mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const HomeScreen()),
                        );
                      }
                    } else {
                      //TÜRKÇE HATA MESAJI GÖSTER
                      if (context.mounted) {
                        String turkceHata = _hataMesajiniTurkceyeCevir(error);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(turkceHata),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    disabledBackgroundColor: Colors.deepPurple.withOpacity(0.6),
                  ),
                  child: _isLoading 
                      ? const SizedBox(
                          height: 24, 
                          width: 24, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        ) 
                      : const Text("GİRİŞ YAP", style: TextStyle(fontSize: 18)),
                ),
              ),
              
              // KAYIT OL BUTONU
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterScreen()),
                  );
                },
                child: const Text("Hesabın yok mu? Kayıt Ol"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // HATALARIN TÜRKÇE HALİ
  String _hataMesajiniTurkceyeCevir(String hataKodu) {
    if (hataKodu.contains('user-not-found')) {
      return "Bu e-posta adresiyle kayıtlı kullanıcı bulunamadı.";
    } else if (hataKodu.contains('wrong-password')) {
      return "Girdiğin şifre yanlış. Lütfen tekrar dene.";
    } else if (hataKodu.contains('invalid-email')) {
      return "Geçersiz bir e-posta adresi girdin.";
    } else if (hataKodu.contains('user-disabled')) {
      return "Bu hesap engellenmiş.";
    } else if (hataKodu.contains('too-many-requests')) {
      return "Çok fazla başarısız deneme yaptın. Biraz bekle.";
    } else if (hataKodu.contains('network-request-failed')) {
      return "İnternet bağlantını kontrol et.";
    } else {
      return "Giriş başarısız. Lütfen bilgileri kontrol et.";
    }
  }

  // ŞİFRE SIFIRLAMA PENCERESİ
  void _showForgotPasswordDialog(BuildContext context) {
    TextEditingController resetEmailController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) { 
        return AlertDialog(
          title: const Text("Şifreni Sıfırla"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Kayıtlı e-posta adresini gir:"),
              const SizedBox(height: 10),
              TextField(
                controller: resetEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: "E-posta Adresi",
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("İptal"),
            ),
            ElevatedButton(
              onPressed: () async {
                String email = resetEmailController.text.trim(); // Boşluk silgisi
                
                if (email.isNotEmpty) {
                  try {
                    debugPrint("Mail gönderiliyor: $email"); 

                    await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
                    
                    debugPrint("Mail başarıyla gönderildi!");

                    if (mounted) {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("✅ Sıfırlama linki gönderildi! Spam kutunu kontrol et."),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 4),
                        ),
                      );
                    }
                  } on FirebaseAuthException catch (e) {
                    // Firebase hataları
                    debugPrint("HATA OLUŞTU: ${e.code}"); 
                    
                    String hataMesaji = "Bir hata oluştu.";
                    if (e.code == 'user-not-found') {
                      hataMesaji = "Bu e-posta ile kayıtlı kullanıcı yok.";
                    } else if (e.code == 'invalid-email') {
                      hataMesaji = "Geçersiz e-posta formatı.";
                    }

                    if (mounted) {
                      // Hata mesajını göster, pencereyi kapatma 
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("❌ $hataMesaji"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } catch (e) {
                    debugPrint("GENEL HATA: $e");
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Lütfen bir e-posta adresi gir.")),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
              child: const Text("Gönder"),
            ),
          ],
        );
      },
    );
  }
}