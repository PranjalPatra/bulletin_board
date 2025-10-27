import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BulletinBoardScreen extends StatefulWidget {
  final User user;
  const BulletinBoardScreen({super.key, required this.user});

  @override
  State<BulletinBoardScreen> createState() => _BulletinBoardScreenState();
}

class _BulletinBoardScreenState extends State<BulletinBoardScreen> {
  final TextEditingController _postCtrl = TextEditingController();
  final CollectionReference _posts = FirebaseFirestore.instance.collection(
    'posts',
  );

  Future<void> _addPost() async {
    final text = _postCtrl.text.trim();
    if (text.isEmpty) return;
    await _posts.add({'text': text});
    _postCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Public Bulletin Board'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () async => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _postCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Write a post',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: _addPost, child: const Text('Post')),
              ],
            ),
          ),
          const Divider(height: 0),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _posts.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No posts yet. Be first!'));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final text = data['text'] as String? ?? '';
                    return ListTile(title: Text(text));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
