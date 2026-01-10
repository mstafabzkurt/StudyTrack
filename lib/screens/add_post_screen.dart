import 'dart:io';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();
  final TextEditingController _postController = TextEditingController();
  
  File? _selectedImage;
  bool _isPosting = false;

  // Fotoğraf Seçme Fonksiyonu
  Future<void> _pickImage() async {
    // Klavyeyi kapat
    FocusScope.of(context).unfocus();
    
    // Galeriyi aç
    File? file = await _storageService.pickImage();
    
    if (file != null && mounted) {
      setState(() {
        _selectedImage = file;
      });
    }
  }

  // Paylaşma Fonksiyonu
  Future<void> _sharePost() async {
    if (_postController.text.trim().isEmpty && _selectedImage == null) return;

    setState(() => _isPosting = true);
    FocusScope.of(context).unfocus();

    try {
      String? imageUrl;

      // Resim varsa yükle
      if (_selectedImage != null) {
        imageUrl = await _storageService.uploadImage(_selectedImage!, "post_images");
      }

      // Postu veritabanına ekle
      await _firestoreService.addPost(
        _postController.text.trim(),
        imageUrl: imageUrl,
      );

      if (mounted) {
        // Başarılı olursa önceki sayfaya dönüyor
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Paylaşıldı! 🚀"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      setState(() => _isPosting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bir hata oluştu."), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Yeni Gönderi"),
        centerTitle: true,
        actions: [
          // Paylaş Butonu 
          TextButton(
            onPressed: _isPosting ? null : _sharePost,
            child: _isPosting 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text("PAYLAŞ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Yazı Alanı
            TextField(
              controller: _postController,
              maxLines: 5,
              maxLength: 280,
              decoration: const InputDecoration(
                hintText: "Bugün neler başardın? Hadi anlat... 💭",
                border: InputBorder.none,
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            
            const SizedBox(height: 20),

            // Fotoğraf Alanı
            if (_selectedImage != null)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.file(
                      _selectedImage!,
                      width: double.infinity,
                      height: 250,
                      fit: BoxFit.cover,
                      cacheWidth: 600, 
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => setState(() => _selectedImage = null),
                      ),
                    ),
                  ),
                ],
              )
            else
              // Fotoğraf Ekleme Butonu 
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.add_a_photo, size: 40, color: Colors.deepPurple),
                      SizedBox(height: 10),
                      Text("Fotoğraf Ekle", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}