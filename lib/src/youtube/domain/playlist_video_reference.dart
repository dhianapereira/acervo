class PlaylistVideoReference {
  const PlaylistVideoReference({
    required this.playlistItemId,
    required this.id,
    required this.title,
  });

  final String playlistItemId;
  final String id;
  final String title;

  factory PlaylistVideoReference.fromJson(Map<String, Object?> json) {
    final snippet = json['snippet'] as Map<String, Object?>? ?? const {};
    final details = json['contentDetails'] as Map<String, Object?>? ?? const {};
    final resourceId =
        snippet['resourceId'] as Map<String, Object?>? ?? const {};
    final videoId =
        details['videoId'] as String? ?? resourceId['videoId'] as String?;
    if (videoId == null || videoId.isEmpty) {
      throw const FormatException('Playlist item does not include a video ID.');
    }
    final playlistItemId = json['id'] as String?;
    if (playlistItemId == null || playlistItemId.isEmpty) {
      throw const FormatException('Playlist item does not include an item ID.');
    }
    return PlaylistVideoReference(
      playlistItemId: playlistItemId,
      id: videoId,
      title: snippet['title'] as String? ?? '(unavailable video)',
    );
  }
}
