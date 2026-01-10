import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  final _authService = AuthService(); 

  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kayıt Ol"),
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_add, size: 80, color: Colors.deepPurple),
              const SizedBox(height: 20),
              const Text(
                "Aramıza Katıl!",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // İSİM KUTUSU
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: "Adın Soyadın",
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),

              // EMAİL KUTUSU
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

              // ŞİFRE KUTUSU
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: "Şifre Belirle",
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),

              // KAYIT BUTONU
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () async {
                    // Kutular boş mu kontrolü
                    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Lütfen email ve şifre alanlarını doldur!")),
                      );
                      return;
                    }

                    setState(() {
                      _isLoading = true;
                    });

                    // Servisle kayıt olmak
                    final error = await _authService.signUp(
                      email: _emailController.text.trim(),
                      password: _passwordController.text.trim(),
                    );

                    setState(() {
                      _isLoading = false;
                    });

                    if (error == null) {  //  Kayıt başarılı
                      
                      if (context.mounted) {  
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Kayıt Başarılı! Giriş yapabilirsin. 🎉"),
                            backgroundColor: Colors.green,
                          ),
                        );
                        Navigator.pop(context); // Giriş ekranına geri dön
                      }
                    } else {
                      // Hata varsa 
                      if (context.mounted) {
                        String turkceHata = _hataMesajiniTurkceyeCevir(error); // TÜRKÇE HATA MESAJI GÖSTER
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
                    : const Text("HESAP OLUŞTUR", style: TextStyle(fontSize: 18)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

   // HATALARIN TÜRKÇE HALİ
  String _hataMesajiniTurkceyeCevir(String hataKodu) {
    if (hataKodu.contains('email-already-in-use')) {
      return "Bu e-posta adresi zaten kayıtlı.";
    } else if (hataKodu.contains('weak-password')) {
      return "Şifre çok zayıf. En az 6 karakter olmalı.";
    } else if (hataKodu.contains('invalid-email')) {
      return "Geçersiz bir e-posta adresi girdin.";
    } else if (hataKodu.contains('network-request-failed')) {
      return "İnternet bağlantını kontrol et.";
    } else {
      return "Kayıt başarısız. Lütfen tekrar dene.";
    }
  }
}