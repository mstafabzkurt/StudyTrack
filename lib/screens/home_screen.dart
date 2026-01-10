import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'login_screen.dart';
import 'timer_screen.dart';
import 'profile_screen.dart'; 
import 'stats_screen.dart'; 
import 'goals_screen.dart'; 
import 'community_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
   

    return Scaffold(
      appBar: AppBar(
        title: const Text("İYİ ÇALIŞMALAR..."),
        centerTitle: true,
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: _firestoreService.getUserData(),
            builder: (context, snapshot) {
              
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.only(right: 16.0),
                  child: SizedBox(
                    width: 24, 
                    height: 24, 
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.deepPurple),
                  ),
                );
              }

              String? photoUrl;
              if (snapshot.hasData && snapshot.data!.exists) {
                final data = snapshot.data!.data() as Map<String, dynamic>?;
                // Veritabanındaki 'photoUrl' alanını kontrol 
                photoUrl = data?['photoUrl'];
              }

              //  PP İkonu Oluştur
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ProfileScreen()),
                    );
                  },
                  child: CircleAvatar(
                    backgroundColor: Colors.deepPurple.shade50,
                    // Eğer fotoğraf varsa göster, yoksa null
                    backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                    // Fotoğraf yoksa ikon
                    child: photoUrl == null ? const Icon(Icons.person, color: Colors.deepPurple)  : null,
                            
                  ),
                ),
              );
            },
          ),
          
          // Çıkış Butonu
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _authService.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                );
              }
            },
          ),
        ],
      ),
      
      
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestoreService.getUserData(),
        builder: (context, userSnapshot) {
          String displayName = 'Öğrenci';

          if (userSnapshot.hasData && userSnapshot.data!.exists) {
            var data = userSnapshot.data!.data() as Map<String, dynamic>?;

            if (data != null) {
              String? rumuz = data['displayName'];
        
              if (rumuz != null && rumuz.isNotEmpty) {
                displayName = rumuz; 
              } 

            }
          }

          return Column(
            children: [
              // 1. ÜST BİLGİ ALANI
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(25, 30, 25, 30),
                decoration: BoxDecoration(
                  color: Colors.deepPurple.shade50,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(30),
                    bottomRight: Radius.circular(30),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Merhaba, $displayName 👋",
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Hedeflerine odaklan, başarı kaçınılmaz! 🚀",
                      style: TextStyle(fontSize: 16, color: Color.fromARGB(255, 211, 4, 4)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // DERS LİSTESİ
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestoreService.getLessons(),
                  builder: (context, snapshot) {
                    
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.deepPurple),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text("Henüz ders kaydı yok. Çalışmaya başla! 👇"));
                    }
                    
                    final lessons = snapshot.data!.docs;
                    
                    return ListView.builder(
                      itemCount: lessons.length,
                      padding: const EdgeInsets.all(16),
                      itemBuilder: (context, index) {
                        var lesson = lessons[index];
                        var data = lesson.data() as Map<String, dynamic>;
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          
                          child: ListTile(
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Derse başlamak için aşağıdaki mor butona basın 🚀"),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            leading: Container( // DERSLER
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.deepPurple.shade100, borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.book, color: Colors.deepPurple),
                            ),
                            title: Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("Toplam: ${data['totalMinutes']} dk"),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _firestoreService.deleteLesson(lesson.id),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      
      // ALTTAKİ BUTONLAR
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            
            // TOPLULUK BUTONU
            FloatingActionButton(
              heroTag: "communityBtn",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CommunityScreen()),
                );
              },
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              child: const Icon(Icons.forum_rounded, size: 28),
            ),

            const SizedBox(width: 12),
            
            // İSTATİSTİK BUTONU
            FloatingActionButton(
              heroTag: "statsBtn",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const StatsScreen()),
                );
              },
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              child: const Icon(Icons.bar_chart_rounded, size: 28),
            ),
            
            const SizedBox(width: 12), 

            // HEDEFLERİM BUTONU
            FloatingActionButton(
              heroTag: "goalsBtn",
              onPressed: () {
                Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (context) => const GoalsScreen())
                );
              },
              backgroundColor: Colors.white,
              foregroundColor: Colors.deepPurple,
              child: const Icon(Icons.track_changes, size: 28),
            ),

            const SizedBox(width: 12), 

            // DERSE BAŞLAMA BUTONU
            FloatingActionButton.extended(
              heroTag: "startTimerBtn",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TimerScreen(),
                  ),
                );
              },
              backgroundColor: Colors.deepPurple,
              icon: const Icon(Icons.play_arrow, color: Colors.white),
              label: const Text("Derse Başla", style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}