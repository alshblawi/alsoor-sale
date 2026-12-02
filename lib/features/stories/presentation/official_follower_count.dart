import 'package:flutter/material.dart';

import '../data/official_story_repository.dart';

/// The official follower total. Only an administrator's request succeeds.
class OfficialFollowerCount extends StatefulWidget {
  const OfficialFollowerCount({super.key, required this.subjectId, this.style});

  final String subjectId;
  final TextStyle? style;

  @override
  State<OfficialFollowerCount> createState() => _OfficialFollowerCountState();
}

class _OfficialFollowerCountState extends State<OfficialFollowerCount> {
  late Future<int?> _count = OfficialStoryRepository.followerCount(
    widget.subjectId,
  );

  @override
  void didUpdateWidget(OfficialFollowerCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subjectId != widget.subjectId) {
      _count = OfficialStoryRepository.followerCount(widget.subjectId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int?>(
      future: _count,
      builder: (context, snapshot) {
        final count = snapshot.data;
        final text = snapshot.connectionState != ConnectionState.done
            ? '…'
            : count == null
            ? '—'
            : '$count';
        return Text(
          text,
          key: const Key('official-follower-count'),
          style: widget.style,
        );
      },
    );
  }
}
