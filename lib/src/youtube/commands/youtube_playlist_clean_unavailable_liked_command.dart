import 'dart:io';

import 'package:args/command_runner.dart';

import 'package:acervo/src/cli/config/environment.dart';
import 'package:acervo/src/youtube/data/youtube_access_token_resolver.dart';
import 'package:acervo/src/youtube/data/youtube_api_client.dart';
import 'package:acervo/src/youtube/data/youtube_oauth_client.dart';

class YouTubePlaylistCleanUnavailableLikedCommand extends Command<int> {
  YouTubePlaylistCleanUnavailableLikedCommand({required this.env}) {
    argParser
      ..addFlag(
        'apply',
        help: 'Remove unavailable items from the liked-videos playlist.',
        negatable: false,
      )
      ..addOption(
        'env-file',
        help: 'Dotenv file to update when refreshing OAuth tokens.',
        defaultsTo: '.env',
      );
  }

  final Environment env;

  @override
  String get name => 'clean-unavailable-liked';

  @override
  String get description =>
      'Finds and optionally removes unavailable videos from liked videos.';

  @override
  Future<int> run() async {
    final shouldApply = argResults!['apply'] as bool;
    final envFilePath = argResults!['env-file'] as String;
    final String? accessToken;
    try {
      accessToken = await resolveYouTubeAccessToken(
        env: env,
        envFilePath: envFilePath,
      );
    } on YouTubeOAuthException catch (error) {
      stderr.writeln(
        'Could not refresh YouTube authorization: ${error.message}',
      );
      stderr.writeln('Run "dart run acervo youtube auth" to authorize again.');
      return 70;
    }
    if (accessToken == null || accessToken.isEmpty) {
      usageException('Run "dart run acervo youtube auth" first.');
    }

    final client = YouTubeApiClient(accessToken: accessToken);
    try {
      final likedPlaylistId = await client.fetchLikedPlaylistId();
      final references = await client.fetchPlaylistVideoReferences(
        likedPlaylistId,
      );
      final accessible = await client.fetchVideosByIds(
        references.map((reference) => reference.id),
      );
      final accessibleIds = accessible.map((video) => video.id).toSet();
      final unavailable = references
          .where((reference) => !accessibleIds.contains(reference.id))
          .toList(growable: false);

      stdout.writeln(
        '${references.length} liked video(s): ${accessible.length} accessible, '
        '${unavailable.length} unavailable.',
      );
      for (final video in unavailable) {
        stdout.writeln('- ${video.title} (${video.id})');
      }

      if (!shouldApply) {
        stdout.writeln(
          'Dry run: use --apply to remove these items from liked videos.',
        );
        return 0;
      }

      var removed = 0;
      for (final video in unavailable) {
        await client.deletePlaylistItem(video.playlistItemId);
        removed += 1;
        stdout.writeln('Removed ${video.title} (${video.id}).');
      }
      stdout.writeln('$removed unavailable liked video(s) removed.');
      return 0;
    } on YouTubeApiException catch (error) {
      stderr.writeln(error);
      return 70;
    } finally {
      client.close();
    }
  }
}
