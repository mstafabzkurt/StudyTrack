import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import 'post_detail_screen.dart';
import 'add_post_screen.dart'; 

String _timeAgo(Timestamp? timestamp) {
  if (timestamp == null) return "Az önce";
  DateTime date = timestamp.toDate();
  Duration diff = DateTime.now().difference(date);
  if (diff.inSeconds < 60) return "Az önce";
  if (diff.inMinutes < 60) return "${diff.inMinutes} dk önce";
  if (diff.inHours < 24) return "${diff.inHours} sa önce";
  return "${diff.inDays} gün önce";
}

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

  Color _getAvatarColor(String username) {
    final List<Color> colors = [
      Colors.blue, Colors.red, Colors.green, Colors.orange, 
      Colors.purple, Colors.teal, Colors.pink, Colors.indigo
    ];
    return colors[username.hashCode % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Topluluk Akışı"), centerTitle: true),
      
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddPostScreen()),
          );
        },
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      
      // VERİLERİ ANLIK OLARAK FİREBASEDEN ÇEKİYOR
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getPosts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurple));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Henüz gönderi yok."));
          }

          var posts = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              var post = posts[index];
              var data = post.data() as Map<String, dynamic>;
              
              String postId = post.id;
              String content = data['content'] ?? "";
              String? imageUrl = data['imageUrl'];
              String username = data['username'] ?? 'Öğrenci';
              String? userPhoto = data['userPhotoUrl'];
              List likes = data['likes'] ?? [];
              bool isLiked = likes.contains(currentUserId);

              return Card(
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: _getAvatarColor(username),
                            backgroundImage: userPhoto != null ? NetworkImage(userPhoto) : null,
                            child: userPhoto == null 
                                ? Text(username.isNotEmpty ? username[0].toUpperCase() : "?", 
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) 
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(_timeAgo(data['createdAt']), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                          ),

                          // SADECE YORUM SAHİBİ KENDİ YORUMUNU SİLEBİLİR.
                          if (currentUserId == data['userId'])
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text("Postu Sil"),
                                    content: const Text("Bu gönderiyi kalıcı olarak silmek istediğine emin misin?"),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text("İptal"),
                                      ),
                                      TextButton(
                                        onPressed: () async {
                                          final messenger = ScaffoldMessenger.of(context);
                                          Navigator.pop(ctx);
                                          try {
                                            await _firestoreService.deletePost(postId, imageUrl); 
                                            if (mounted) {
                                              messenger.showSnackBar(
                                                const SnackBar(content: Text("Gönderi silindi"), backgroundColor: Colors.orange),
                                              );
                                            }
                                          } catch (e) {
                                            if (mounted) {
                                              messenger.showSnackBar(
                                                const SnackBar(content: Text("Hata oluştu"), backgroundColor: Colors.red),
                                              );
                                            }
                                          }
                                        },
                                        child: const Text("SİL", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (content.isNotEmpty)
                        Text(content, style: const TextStyle(fontSize: 15)),
                      
                      if (imageUrl != null && imageUrl.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              imageUrl,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Container(
                                  height: 200, width: double.infinity,
                                  color: Colors.grey.shade200,
                                  child: const Center(child: CircularProgressIndicator()),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) => const SizedBox(),
                            ),
                          ),
                        ),
                      const SizedBox(height: 15),
                      const Divider(),

                      // BEĞENİ VE YORUM İŞLEMLERİ BURDAN YAPILIYOR
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          TextButton.icon(
                            onPressed: () => _firestoreService.toggleLike(postId, likes),
                            icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : Colors.grey),
                            label: Text("${likes.length}"),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (context) => PostDetailScreen(postId: postId, postData: data)));
                            },
                            icon: const Icon(Icons.comment_outlined, color: Colors.grey),
                            label: Text("${data['commentCount'] ?? 0}"),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}