import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/pwrzone_widgets.dart';
import 'public_profile_screen.dart';

class CommentsScreen extends StatefulWidget {
  final Post post;

  const CommentsScreen({super.key, required this.post});

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final _commentController = TextEditingController();
  List<Comment> _comments = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await ApiService().getComments(widget.post.id);
      if (mounted) setState(() => _comments = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final created = await ApiService().addComment(widget.post.id, text);
      _commentController.clear();
      AppState().updatePostCommentCount(widget.post.id, 1);
      if (mounted) {
        setState(() => _comments = [..._comments, created]);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    try {
      await ApiService().deleteComment(widget.post.id, comment.id);
      AppState().updatePostCommentCount(widget.post.id, -1);
      if (mounted) {
        setState(() {
          _comments = _comments.where((c) => c.id != comment.id).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AppState().currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Коментари')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: PwrCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(
                        avatarUrl: widget.post.userAvatarUrl,
                        fallbackName: widget.post.userName,
                        radius: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.post.userName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (widget.post.spotName != null)
                        VerifiedClubBadge(
                          label: widget.post.spotName!,
                          color: PwrZoneColors.primaryCyan,
                          icon: Icons.place_outlined,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.post.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: PwrZoneColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? EmptyStateView(
                    icon: Icons.error_outline,
                    title: 'Грешка при зареждане',
                    subtitle: _error,
                    action: ElevatedButton(
                      onPressed: _loadComments,
                      child: const Text('Опитай отново'),
                    ),
                  )
                : _comments.isEmpty
                ? const EmptyStateView(
                    icon: Icons.chat_bubble_outline,
                    title: 'Все още няма коментари',
                    subtitle: 'Бъдете първият, който ще коментира поста.',
                  )
                : RefreshIndicator(
                    onRefresh: _loadComments,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: _comments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final comment = _comments[index];
                        final isOwn =
                            currentUserId != null &&
                            comment.userId == currentUserId;
                        return PwrCard(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PublicProfileScreen(
                                      userId: comment.userId,
                                    ),
                                  ),
                                ),
                                child: UserAvatar(
                                  avatarUrl: comment.userAvatarUrl,
                                  fallbackName: comment.userName,
                                  radius: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            comment.userName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          PwrDateUtils.relativeTime(
                                            comment.createdAtUtc,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: PwrZoneColors.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      comment.content,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ],
                                ),
                              ),
                              if (isOwn)
                                IconButton(
                                  tooltip: 'Изтрий коментар',
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: PwrZoneColors.errorRose,
                                  ),
                                  onPressed: () => _deleteComment(comment),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: const BoxDecoration(
              color: PwrZoneColors.surface,
              border: Border(top: BorderSide(color: PwrZoneColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        hintText: 'Напиши коментар...',
                      ),
                      onSubmitted: (_) => _addComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: PwrZoneColors.primaryCyan,
                      foregroundColor: PwrZoneColors.scaffoldBg,
                    ),
                    onPressed: _isSubmitting ? null : _addComment,
                    icon: const Icon(Icons.send),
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
