import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // GALERİDEN FOTOĞRAF SEÇME 
  Future<File?> pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery, 
        imageQuality: 30, 
        maxWidth: 600,    
        maxHeight: 600,
        requestFullMetadata: false, 
      );
      
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print("Resim seçme hatası: $e");
      return null;
    }
  }

  // FOTOĞRAFI FIREBASE'E YÜKLEME 
  Future<String?> uploadImage(File file, String folderName) async {
    try {
      String fileName = "${DateTime.now().millisecondsSinceEpoch}.jpg";
      Reference ref = _storage.ref().child(folderName).child(fileName);
      UploadTask uploadTask = ref.putFile(file);
      TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print("Resim yükleme hatası: $e");
      return null;
    }
  }
}