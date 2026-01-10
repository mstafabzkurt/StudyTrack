import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';

// ZAMAN HESAPLAYICI 
String _timeAgo(Timestamp? timestamp) {
  if (timestamp == null) return "Az önce";
  DateTime date = timestamp.toDate();
  Duration diff = DateTime.now().difference(date);
  if (diff.inSeconds < 60) return "Az önce";
  if (diff.inMinutes < 60) return "${diff.inMinutes} dk önce";
  if (diff.inHours < 24) return "${diff.inHours} sa önce";
  return "${diff.inDays} gün önce";
}

class PostDetailScreen extends StatefulWidget {
  final String postId;
  final Map<String, dynamic> postData; 

  const PostDetailScreen({
    super.key,
    required this.postId,
    required this.postData,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _commentController = TextEditingController();
  final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

  // Avatar Renkleri (Hata almamak için buraya da ekledik)
  final List<Map<String, dynamic>> avatars = [
    {'emoji': '🤓', 'color': Colors.blue},
    {'emoji': '👩‍💻', 'color': Colors.purple},
    {'emoji': '🦉', 'color': Colors.indigo},
    {'emoji': '📚', 'color': Colors.orange},
    {'emoji': '🚀', 'color': Colors.redAccent},
    {'emoji': '🧘', 'color': Colors.teal},
  ];

  @override
  Widget build(BuildContext context) {
    // GÖNDEREN VERİLERİ
    String username = widget.postData['username'] ?? 'Öğrenci';
    String content = widget.postData['content'];
    int avatarIdx = widget.postData['userAvatarIndex'] ?? 0;
    if (avatarIdx >= avatars.length) avatarIdx = 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Gönderi Detayı"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // GÖNDERİ KARTI 
          Container(
            color: Colors.grey.shade50,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: avatars[avatarIdx]['color'],
                      child: Text(avatars[avatarIdx]['emoji']),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(username, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(_timeAgo(widget.postData['createdAt']), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(content, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          const Divider(height: 1),

          // 2. YORUMLAR LİSTESİ
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getComments(widget.postId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text("Henüz yorum yok. İlk yorumu sen yaz! 👇", style: TextStyle(color: Colors.grey)),
                  );
                }

                var comments = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: comments.length,
                  itemBuilder: (context, index) {
                    var comment = comments[index];
                    var data = comment.data() as Map<String, dynamic>;
                    
                    bool isMyComment = data['userId'] == currentUserId;
                    int cAvatarIdx = data['userAvatarIndex'] ?? 0;
                    if (cAvatarIdx >= avatars.length) cAvatarIdx = 0;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 5, horizontal: 5),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: avatars[cAvatarIdx]['color'],
                        child: Text(avatars[cAvatarIdx]['emoji'], style: const TextStyle(fontSize: 16)),
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(data['username'] ?? 'Öğrenci', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text(_timeAgo(data['createdAt']), style: const TextStyle(fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                      subtitle: Text(data['content'], style: const TextStyle(color: Colors.black87)),
                      trailing: isMyComment 
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18, color: Colors.grey),
                            onPressed: () => _firestoreService.deleteComment(widget.postId, comment.id),
                          )
                        : null,
                    );
                  },
                );
              },
            ),
          ),

          // YORUM YAZMA KUTUSU
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5, offset: Offset(0, -2))],
            ),
            child: SafeArea( 
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: "Yorum yaz...",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: Colors.deepPurple,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: () {
                        if (_commentController.text.trim().isNotEmpty) {
                          _firestoreService.addComment(widget.postId, _commentController.text.trim());
                          _commentController.clear();
                          FocusScope.of(context).unfocus(); 
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}