import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../utils/constants.dart';

class PgReviewsSection extends StatefulWidget {
  final String pgId;

  const PgReviewsSection({super.key, required this.pgId});

  @override
  State<PgReviewsSection> createState() => _PgReviewsSectionState();
}

class _PgReviewsSectionState extends State<PgReviewsSection> {
  Future<void> _writeReview(UserModel user) async {
    var rating = 5;
    final controller = TextEditingController();
    final comment = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Rate this PG'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    tooltip: '${index + 1} stars',
                    onPressed: () => setDialogState(() => rating = index + 1),
                    icon: Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: controller,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Your review',
                  hintText: 'Share your experience (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (comment == null || !mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.pgsCollection)
          .doc(widget.pgId)
          .collection('reviews')
          .doc(user.uid)
          .set({
        'authorUid': user.uid,
        'authorName': user.name,
        'rating': rating,
        'comment': comment,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit review: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ratings & Reviews',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            if (user?.role == UserRole.user && AppEnv.isFirebaseReady)
              TextButton.icon(
                onPressed: () => _writeReview(user!),
                icon: const Icon(Icons.rate_review_outlined, size: 18),
                label: const Text('Write a review'),
              ),
          ],
        ),
        if (!AppEnv.isFirebaseReady)
          const Text('Reviews are available when connected to Firebase.')
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection(AppConstants.pgsCollection)
                .doc(widget.pgId)
                .collection('reviews')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Could not load reviews right now.');
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Text('Be the first to review.');

              final average = docs.fold<double>(
                    0,
                    (total, doc) =>
                        total +
                        ((doc.data()['rating'] as num?)?.toDouble() ?? 0),
                  ) /
                  docs.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        '${average.toStringAsFixed(1)} (${docs.length})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  ...docs.map((doc) {
                    final review = doc.data();
                    final text = review['comment'] as String? ?? '';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              review['authorName'] as String? ??
                                  'PG Finder user',
                            ),
                          ),
                          const Icon(Icons.star, color: Colors.amber, size: 16),
                          Text('${review['rating'] ?? 0}'),
                        ],
                      ),
                      subtitle: Text(
                        text.isNotEmpty ? text : 'No written comment.',
                      ),
                    );
                  }),
                ],
              );
            },
          ),
      ],
    );
  }
}
