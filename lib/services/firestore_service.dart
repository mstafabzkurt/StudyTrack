import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class FirestoreService {
  // FIREBASE TANIMLAMALARI
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // KULLANICI ID'SİNİ ANLIK OLARAK ÇEKEN GETTER
  String? get userId => _auth.currentUser?.uid;

  // KOLEKSİYON KISAYOLLARI
  CollectionReference get _posts => _firestore.collection('community_posts');
  CollectionReference get _users => _firestore.collection('users');


  // FIREBASE'E DERS EKLEME
  Future<void> addLesson(String lessonName) async {
    if (userId == null) return;
    await _users.doc(userId).collection('lessons').add({
      'name': lessonName,
      'totalMinutes': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // FIREBASE'DEN DERSLERİ GETİRME
  Stream<QuerySnapshot> getLessons() {
    if (userId == null) return const Stream.empty();
    return _users
        .doc(userId)
        .collection('lessons')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // FİREBASE'DEN DERS SİLME
  Future<void> deleteLesson(String lessonId) async {
    if (userId == null) return;
    await _users.doc(userId).collection('lessons').doc(lessonId).delete();
  }


  // SAYAÇ BİTİNCE FİREBASE E KAYDOLSUN
  Future<void> saveLessonSession(String lessonId, String lessonName, int addedMinutes) async {
    if (userId == null) return;

    // FİREBASEDEKİ ANLIK SÜREYİ GÜNCELLE
    await _users.doc(userId).collection('lessons').doc(lessonId).update({
      'totalMinutes': FieldValue.increment(addedMinutes),
    });

    // GEÇMİŞİ FİREBASE E KAYDET
    await _users.doc(userId).collection('study_sessions').add({
      'lessonName': lessonName,
      'minutes': addedMinutes,
      'date': FieldValue.serverTimestamp(),
    });

    // TÜM SÜREYİ GÜNCELLE
    await _users.doc(userId).set({
      'globalMinutes': FieldValue.increment(addedMinutes),
    }, SetOptions(merge: true));
  }

  // MANUEL DERS KAYDI FİREBASE'E EKLENSİN
  Future<void> addManualSession(String lessonId, String lessonName, int minutes, DateTime pickedDate) async {
    if (userId == null) return;

    await _users.doc(userId).collection('lessons').doc(lessonId).update({
      'totalMinutes': FieldValue.increment(minutes),
    });

    await _users.doc(userId).collection('study_sessions').add({
      'lessonName': lessonName,
      'minutes': minutes,
      'date': Timestamp.fromDate(pickedDate),
    });

    await _users.doc(userId).set({
      'globalMinutes': FieldValue.increment(minutes),
    }, SetOptions(merge: true));
  }

  // İSİM GİREREK MANUEL KAYIT 
  Future<void> addManualSessionByName(String lessonName, int minutes, DateTime pickedDate) async {
    if (userId == null) return;

    String cleanName = lessonName.trim();
    if (cleanName.isEmpty) return;

    var query = await _users
        .doc(userId)
        .collection('lessons')
        .where('name', isEqualTo: cleanName)
        .limit(1)
        .get();

    String targetLessonId;

    if (query.docs.isNotEmpty) {
      targetLessonId = query.docs.first.id;
    } else {
      var newDoc = await _users.doc(userId).collection('lessons').add({
        'name': cleanName,
        'totalMinutes': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      targetLessonId = newDoc.id;
    }

    await _users.doc(userId).collection('lessons').doc(targetLessonId).update({
      'totalMinutes': FieldValue.increment(minutes),
    });

    await _users.doc(userId).collection('study_sessions').add({
      'lessonName': cleanName,
      'minutes': minutes,
      'date': Timestamp.fromDate(pickedDate),
    });

    await _users.doc(userId).set({
      'globalMinutes': FieldValue.increment(minutes),
    }, SetOptions(merge: true));
  }


  // KULLANICI BİLGİSİNİ ÇEKME
  Stream<DocumentSnapshot> getUserData() {
    if (userId == null) return const Stream.empty();
    return _users.doc(userId).snapshots();
  }

  // PROFİLİ GÜNCELLE 
  Future<void> updateUserProfile({
    required String fullName,
    required String username,
    required String department,
    required String grade,
    required String age,
    required int avatarIndex,
  }) async {
    if (userId == null) return;

    await _users.doc(userId).set({
      'fullName': fullName,
      'displayName': username,
      'department': department,
      'grade': grade,
      'age': age,
      'avatarIndex': avatarIndex,
    }, SetOptions(merge: true));
  }

  // PROFİL FOTOSU GÜNCELLEME
  Future<void> updateProfilePhoto(String photoUrl) async {
    if (userId == null) return;
    await _users.doc(userId).set({
      'photoUrl': photoUrl,
    }, SetOptions(merge: true));
  }



  // HEDEFLERİ KAYDET
  Future<void> updateGoal(String type, int minutes) async {
    if (userId == null) return;
    await _users.doc(userId).collection('goals').doc('settings').set({
      type: minutes,
    }, SetOptions(merge: true));
  }

  // HEDEFLERİ GETİR
  Stream<DocumentSnapshot> getGoals() {
    if (userId == null) return const Stream.empty();
    return _users.doc(userId).collection('goals').doc('settings').snapshots();
  }

  // BU HAFTANIN ÇALIŞMALARINI GETİR
  Stream<QuerySnapshot> getThisWeekSessions() {
    if (userId == null) return const Stream.empty();
    DateTime now = DateTime.now();
    DateTime startOfWeek = DateTime(now.year, now.month, now.day - (now.weekday - 1));

    return _users
        .doc(userId)
        .collection('study_sessions')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfWeek))
        .snapshots();
  }

  // BUGÜNÜN ÇALIŞMALARINI GETİR
  Stream<QuerySnapshot> getTodaySessions() {
    if (userId == null) return const Stream.empty();
    DateTime now = DateTime.now();
    DateTime startOfDay = DateTime(now.year, now.month, now.day);

    return _users
        .doc(userId)
        .collection('study_sessions')
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .snapshots();
  }

  // İSTATİSTİKLERİ SIFIRLA
  Future<void> resetStatistics() async {
    if (userId == null) return;

    var sessionsSnapshot = await _users.doc(userId).collection('study_sessions').get();
    for (var doc in sessionsSnapshot.docs) {
      await doc.reference.delete();
    }

    var lessonsSnapshot = await _users.doc(userId).collection('lessons').get();
    for (var doc in lessonsSnapshot.docs) {
      await doc.reference.update({'totalMinutes': 0});
    }

    await _users.doc(userId).set({
      'globalMinutes': 0,
    }, SetOptions(merge: true));
  }


  // POST EKLEME
  Future<void> addPost(String content, {String? imageUrl}) async {
    User? user = _auth.currentUser;
    if (user != null) {
      DocumentSnapshot userDoc = await _users.doc(user.uid).get();
      
      String username = 'Öğrenci';
      String? userPhotoUrl; 

      if (userDoc.exists) {
        Map<String, dynamic>? data = userDoc.data() as Map<String, dynamic>?;
        if (data != null) {
           username = data['displayName'] ?? data['name'] ?? 'Öğrenci';
           userPhotoUrl = data['photoUrl']; 
        }
      }

      await _posts.add({
        'userId': user.uid,
        'username': username,
        'userPhotoUrl': userPhotoUrl, 
        'content': content,
        'imageUrl': imageUrl, 
        'createdAt': FieldValue.serverTimestamp(),
        'likes': [],
        'commentCount': 0,
      });
    }
  }

  // GÖNDERİLERİ GETİR
  Stream<QuerySnapshot> getPosts() {
    return _posts.orderBy('createdAt', descending: true).snapshots();
  }

  // BEĞENİ İŞLEMİ
  Future<void> toggleLike(String postId, List<dynamic> likes) async {
    if (userId == null) return;
    DocumentReference postRef = _posts.doc(postId);

    if (likes.contains(userId)) {
      await postRef.update({
        'likes': FieldValue.arrayRemove([userId])
      });
    } else {
      await postRef.update({
        'likes': FieldValue.arrayUnion([userId])
      });
    }
  }

  // GÖNDERİ SİLME
  Future<void> deletePost(String postId, String? imageUrl) async {
    try {
      if (imageUrl != null && imageUrl.isNotEmpty) {
        await FirebaseStorage.instance.refFromURL(imageUrl).delete();
      }
    } catch (e) {
    }
    await _posts.doc(postId).delete();
  }


  // YORUM EKLE
  Future<void> addComment(String postId, String content) async {
    if (userId == null) return;

    DocumentSnapshot userDoc = await _users.doc(userId).get();
    if (!userDoc.exists) return;

    Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
    String username = userData['displayName'] ?? userData['name'] ?? 'Öğrenci';
    int avatarIndex = userData['avatarIndex'] ?? 0;

    await _posts.doc(postId).collection('comments').add({
      'userId': userId,
      'username': username,
      'userAvatarIndex': avatarIndex,
      'content': content,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _posts.doc(postId).update({
      'commentCount': FieldValue.increment(1),
    });
  }

  // YORUMLARI GETİR
  Stream<QuerySnapshot> getComments(String postId) {
    return _posts
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  // YORUM SİL
  Future<void> deleteComment(String postId, String commentId) async {
    await _posts.doc(postId).collection('comments').doc(commentId).delete();
    await _posts.doc(postId).update({
      'commentCount': FieldValue.increment(-1),
    });
  }
}