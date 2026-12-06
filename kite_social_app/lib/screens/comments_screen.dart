import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../state/app_state.dart';
import '../theme/pwrzone_theme.dart';
import '../widgets/apple_widgets.dart';
import '../widgets/pwrzone_widgets.dart';
import 'public_profile_screen.dart';
import 'spot_detail_screen.dart';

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

  void _openSpotById(String spotId) {
    final sp = AppState().spots.where((s) => s.id == spotId).firstOrNull;
    if (sp != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: sp)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final currentUserId = AppState().currentUser?.id;
    final p = widget.post;

    return Scaffold(
      backgroundColor: pz.bg,
      appBar: AppBar(
        backgroundColor: pz.glassBg,
        title: const Text('Нишка'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: pz.hairline),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadComments,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  // Focal Post
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: pz.hairline, width: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PublicProfileScreen(userId: p.userId),
                                ),
                              ),
                              child: RoleAvatar(
                                initials: p.authorInitials,
                                badgeType: p.badgeType,
                                size: 44,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          p.displayAuthor,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: pz.text,
                                          ),
                                        ),
                                      ),
                                      if (p.badgeType != 'none') ...[
                                        const SizedBox(width: 5),
                                        RoleBadge(badgeType: p.badgeType),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    '@${p.userName} · ${PwrDateUtils.relativeTime(p.createdAtUtc)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: pz.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (p.spotId != null && p.spotName != null)
                              GestureDetector(
                                onTap: () => _openSpotById(p.spotId!),
                                child: Text(
                                  p.spotName!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: pz.accent,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          p.content,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.45,
                            color: pz.text,
                          ),
                        ),
                        if (p.sessionSummary != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: pz.card,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${p.sessionSummary!.durationMinutes} мин · ${p.sessionSummary!.kiteSize.round()} m² · ${p.sessionSummary!.boardLabel}'
                                    '${p.sessionSummary!.windKnots != null ? ' · ${p.sessionSummary!.windKnots!.round()} kts' : ''}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: pz.textSecondary,
                                    ),
                                  ),
                                ),
                                if (p.sessionSummary!.jumpHeightMeters != null)
                                  Text(
                                    '${p.sessionSummary!.jumpHeightMeters!.toStringAsFixed(1)} m',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: pz.gold,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (p.quote != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: pz.card,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.quote!.author,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: pz.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.quote!.title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: pz.accent,
                                  ),
                                ),
                                Text(
                                  p.quote!.meta,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: pz.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Divider(height: 0.5, color: pz.hairline),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _ThreadStat(count: p.quotesCount, label: 'Цитата'),
                            const SizedBox(width: 18),
                            _ThreadStat(
                              count: p.likesCount,
                              label: 'Харесвания',
                            ),
                            const SizedBox(width: 18),
                            _ThreadStat(
                              count: _comments.length,
                              label: 'Отговора',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: EmptyStateView(
                        icon: Icons.error_outline,
                        title: 'Грешка при зареждане',
                        subtitle: _error,
                        action: ElevatedButton(
                          onPressed: _loadComments,
                          child: const Text('Опитай отново'),
                        ),
                      ),
                    )
                  else if (_comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'Все още няма отговори в нишката.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: pz.textSecondary,
                        ),
                      ),
                    )
                  else
                    for (final c in _comments)
                      _ThreadReplyTile(
                        comment: c,
                        isOwn: currentUserId != null && c.userId == currentUserId,
                        onDelete: () => _deleteComment(c),
                      ),
                ],
              ),
            ),
          ),
          // Docked Frosted Reply Pill Bar
          FrostedBar(
            backgroundColor: pz.glassBg,
            border: Border(top: BorderSide(color: pz.hairline, width: 0.5)),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: pz.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: pz.hairline, width: 0.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        decoration: InputDecoration(
                          hintText: 'Отговори в нишката...',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 8,
                          ),
                          hintStyle: TextStyle(color: pz.textSecondary),
                        ),
                        onSubmitted: (_) => _addComment(),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _addComment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: pz.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Отговори',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadStat extends StatelessWidget {
  final int count;
  final String label;

  const _ThreadStat({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    return Text.rich(
      TextSpan(
        style: TextStyle(fontSize: 13, color: pz.textSecondary),
        children: [
          TextSpan(
            text: '$count ',
            style: TextStyle(fontWeight: FontWeight.w700, color: pz.text),
          ),
          TextSpan(text: label),
        ],
      ),
    );
  }
}

class _ThreadReplyTile extends StatelessWidget {
  final Comment comment;
  final bool isOwn;
  final VoidCallback onDelete;

  const _ThreadReplyTile({
    required this.comment,
    required this.isOwn,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final pz = context.pz;
    final hasFollowUp = comment.followUp != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: pz.hairline, width: 0.5)),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              PublicProfileScreen(userId: comment.userId),
                        ),
                      ),
                      child: RoleAvatar(
                        initials: comment.initials,
                        badgeType: comment.badgeType,
                        size: 36,
                      ),
                    ),
                    if (hasFollowUp) ...[
                      const SizedBox(height: 6),
                      Expanded(
                        child: Container(
                          width: 2,
                          decoration: BoxDecoration(
                            color: pz.threadLine,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: hasFollowUp ? 12 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                comment.displayAuthor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: pz.text,
                                ),
                              ),
                            ),
                            if (comment.badgeType != 'none') ...[
                              const SizedBox(width: 5),
                              RoleBadge(badgeType: comment.badgeType),
                            ],
                            const SizedBox(width: 6),
                            Text(
                              '· ${PwrDateUtils.relativeTime(comment.createdAtUtc)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: pz.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          comment.content,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.35,
                            color: pz.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isOwn)
                  IconButton(
                    tooltip: 'Изтрий коментар',
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: pz.red,
                    ),
                    onPressed: onDelete,
                  ),
              ],
            ),
          ),
          if (comment.followUp != null) ...[
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RoleAvatar(
                  initials: comment.followUp!.initials,
                  badgeType: comment.followUp!.badgeType,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              comment.followUp!.displayAuthor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: pz.text,
                              ),
                            ),
                          ),
                          if (comment.followUp!.badgeType != 'none') ...[
                            const SizedBox(width: 5),
                            RoleBadge(badgeType: comment.followUp!.badgeType),
                          ],
                          const SizedBox(width: 6),
                          Text(
                            '· ${PwrDateUtils.relativeTime(comment.followUp!.createdAtUtc)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: pz.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        comment.followUp!.content,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          color: pz.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
