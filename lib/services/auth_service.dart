import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  //  KAYIT OLMA FONKSİYONU 
  Future<String?> signUp({required String email, required String password}) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      return null; 
    } on FirebaseAuthException catch (e) {
      return e.code; 
    } catch (e) {
      return "Bilinmeyen hata: ${e.toString()}";
    }
  }

  //  GİRİŞ YAPMA FONKSİYONU 
  Future<String?> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null; 
    } on FirebaseAuthException catch (e) {
      return e.code; // 
    } catch (e) {
      return "Giriş hatası: ${e.toString()}";
    }
  }

  // ÇIKIŞ YAPMA FONKSİYONU 
  Future<void> signOut() async {
    await _auth.signOut();
  }
}