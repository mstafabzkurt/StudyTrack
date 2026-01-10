import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart'; 
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();

  // Controllerlar
  final TextEditingController _nameController = TextEditingController(); 
  final TextEditingController _usernameController = TextEditingController(); // Rumuz
  final TextEditingController _deptController = TextEditingController();
  final TextEditingController _gradeController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  String? _currentPhotoUrl; 
  bool _isLoading = false;  
  bool _isSaving = false;   

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // 1. KULLANICI VERİLERİNİ ÇEKME İŞLEMLERİ
  Future<void> _loadUserData() async {
    String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        setState(() {
          _nameController.text = data['name'] ?? data['fullName'] ?? ""; 
          _usernameController.text = data['displayName'] ?? "";
          _deptController.text = data['department'] ?? "";
          _gradeController.text = data['grade'] ?? "";
          _ageController.text = data['age'] ?? "";
          _currentPhotoUrl = data['photoUrl']; 
        });
      }
    }
  }

  // FOTOĞRAF YÜKLEME
  Future<void> _pickAndUploadPhoto() async {
    File? file = await _storageService.pickImage();
    
    if (file != null) {
      setState(() => _isLoading = true);

      String? downloadUrl = await _storageService.uploadImage(file, "profile_images");

      if (downloadUrl != null) { 
        await _firestoreService.updateProfilePhoto(downloadUrl);
        
        setState(() {
          _currentPhotoUrl = downloadUrl;
        });
        
        if(mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profil fotoğrafı güncellendi! 📸"), backgroundColor: Colors.green));
        }
      } else {
        if(mounted) {
           ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Yükleme başarısız oldu."), backgroundColor: Colors.red));
        }
      }

      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profilim"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: () async {
              await _authService.signOut();
              if (context.mounted) {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              }
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            
            // PROFİL FOTOĞRAFI ALANI
            Center(
              child: Stack(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200, 
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.deepPurple, width: 2),
                      image: _currentPhotoUrl != null 
                          ? DecorationImage(
                              image: NetworkImage(_currentPhotoUrl!), 
                              fit: BoxFit.cover,
                            ) 
                          : null,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : (_currentPhotoUrl == null 
                            ? const Icon(Icons.person, size: 60, color: Colors.grey) 
                            : null),
                  ),

                  // SAĞ ALTTA KAMERA GÖRÜNMESİ İÇİN
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickAndUploadPhoto,
                      child: Container(
                        height: 40,
                        width: 40,
                        decoration: BoxDecoration(
                          color: Colors.deepPurple,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // FORM ALANI
            _buildTextField("Ad Soyad", _nameController, Icons.person),
            const SizedBox(height: 15),
            _buildTextField("Rumuz", _usernameController, Icons.tag),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(child: _buildTextField("Bölüm", _deptController, Icons.school)),
                const SizedBox(width: 15),
                Expanded(child: _buildTextField("Sınıf", _gradeController, Icons.timeline)),
              ],
            ),
            const SizedBox(height: 15),
            _buildTextField("Yaş", _ageController, Icons.cake, isNumber: true),

            const SizedBox(height: 30),

            // KAYDET BUTONU
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : () async {
                  setState(() => _isSaving = true);                   
                  String? uid = FirebaseAuth.instance.currentUser?.uid;
                  if (uid != null) {
                    await FirebaseFirestore.instance.collection('users').doc(uid).set({
                      'name': _nameController.text.trim(),        
                      'fullName': _nameController.text.trim(),    
                      'displayName': _usernameController.text.trim(),
                      'department': _deptController.text.trim(),
                      'grade': _gradeController.text.trim(),
                      'age': _ageController.text.trim(),
                    }, SetOptions(merge: true));;
                  }

                  setState(() => _isSaving = false);
                  
                  if(mounted) {
                     ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Profil bilgileri kaydedildi! ✅"), backgroundColor: Colors.green),
                    );
                    
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("KAYDET", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepPurple),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}