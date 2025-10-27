import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'models/post.dart';

class BulletinBoardScreen extends StatefulWidget {
  final User user;
  const BulletinBoardScreen({super.key, required this.user});

  @override
  State<BulletinBoardScreen> createState() => _BulletinBoardScreenState();
}

class _BulletinBoardScreenState extends State<BulletinBoardScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _postCtrl = TextEditingController();

  late final CollectionReference _posts;
  late final CollectionReference _bookmarks;

  @override
  void initState() {
    super.initState();
    _posts = FirebaseFirestore.instance.collection('posts');
    _bookmarks = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .collection('bookmarks');
  }

  Future<void> _addPost() async {
    final text = _postCtrl.text.trim();
    if (text.isEmpty) return;
    await _posts.add({
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
      'authorUid': widget.user.uid,
    });
    _postCtrl.clear();
  }

  Future<void> _toggleBookmark(Post post) async {
    final docRef = _bookmarks.doc(post.id);
    final snap = await docRef.get();
    if (snap.exists) {
      await docRef.delete();
    } else {
      await docRef.set({
        'postId': post.id,
        'text': post.text,
        'createdAt': post.createdAt != null
            ? Timestamp.fromDate(post.createdAt!)
            : FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<Set<String>> _bookmarkIdsStream() {
    return _bookmarks.snapshots().map((s) => s.docs.map((d) => d.id).toSet());
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'just now';
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Bulletin Board'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'All Posts'),
              Tab(text: 'My Bookmarks'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: () async => FirebaseAuth.instance.signOut(),
            ),
          ],
        ),
        body: TabBarView(
          children: [
            // Tab 1: All Posts
            Column(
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
                      ElevatedButton(
                        onPressed: _addPost,
                        child: const Text('Post'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 0),
                Expanded(
                  child: StreamBuilder<Set<String>>(
                    stream: _bookmarkIdsStream(),
                    builder: (context, bmSnap) {
                      final bookmarked = bmSnap.data ?? <String>{};

                      return StreamBuilder<QuerySnapshot>(
                        stream: _posts
                            .orderBy('createdAt', descending: true)
                            .snapshots(),
                        builder: (context, postSnap) {
                          if (postSnap.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          if (postSnap.hasError) {
                            return Center(
                              child: Text('Error: ${postSnap.error}'),
                            );
                          }
                          final docs = postSnap.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return const Center(
                              child: Text('No posts yet. Be first!'),
                            );
                          }

                          final posts = docs.map(Post.fromDoc).toList();
                          return ListView.builder(
                            itemCount: posts.length,
                            itemBuilder: (context, i) {
                              final p = posts[i];
                              final isBookmarked = bookmarked.contains(p.id);
                              return ListTile(
                                title: Text(p.text),
                                subtitle: Text(_formatDate(p.createdAt)),
                                trailing: IconButton(
                                  tooltip: isBookmarked
                                      ? 'Remove bookmark'
                                      : 'Add bookmark',
                                  icon: Icon(
                                    isBookmarked
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: isBookmarked ? Colors.amber : null,
                                  ),
                                  onPressed: () => _toggleBookmark(p),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),

            // Tab 2: My Bookmarks
            StreamBuilder<QuerySnapshot>(
              stream: _bookmarks
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Error: ${snap.error}'));
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No bookmarks yet.'));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data = docs[i].data() as Map<String, dynamic>;
                    final text = data['text'] as String? ?? '';
                    final ts = data['createdAt'] as Timestamp?;
                    final dt = ts?.toDate();
                    return ListTile(
                      title: Text(text),
                      subtitle: Text(_formatDate(dt)),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
