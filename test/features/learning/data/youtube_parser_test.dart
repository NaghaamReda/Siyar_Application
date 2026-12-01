import 'package:flutter_test/flutter_test.dart';
import 'package:siyar_al_sahaba/features/learning/data/youtube_parser.dart';

void main() {
  group('YouTubeParser Utility Tests', () {
    const canonicalId = 'dQw4w9WgXcQ';

    test('1. Validates canonical 11-char ID directly', () {
      expect(YouTubeParser.isValidVideoId(canonicalId), isTrue);
      expect(YouTubeParser.extractVideoId(canonicalId), canonicalId);
    });

    test('2. Extracts ID from various valid YouTube URL formats', () {
      final testCases = [
        'https://www.youtube.com/watch?v=$canonicalId',
        'http://www.youtube.com/watch?v=$canonicalId',
        'https://youtube.com/watch?v=$canonicalId',
        'https://m.youtube.com/watch?v=$canonicalId',
        'https://www.youtube.com/watch?v=$canonicalId&feature=emb_title&t=15s',
        'https://youtu.be/$canonicalId',
        'http://youtu.be/$canonicalId',
        'https://youtu.be/$canonicalId?t=120',
        'https://www.youtube.com/embed/$canonicalId',
        'https://www.youtube.com/v/$canonicalId',
        'https://www.youtube.com/shorts/$canonicalId',
      ];

      for (final url in testCases) {
        expect(
          YouTubeParser.extractVideoId(url),
          canonicalId,
          reason: 'Failed to extract from: $url',
        );
      }
    });

    test('3. Rejects invalid, malformed, or blank inputs', () {
      expect(YouTubeParser.extractVideoId(null), isNull);
      expect(YouTubeParser.extractVideoId(''), isNull);
      expect(YouTubeParser.extractVideoId('   '), isNull);
      expect(YouTubeParser.extractVideoId('https://example.com/not-youtube'), isNull);
      expect(YouTubeParser.extractVideoId('shortId'), isNull);
      expect(YouTubeParser.extractVideoId('tooLongVideoIdHere123456789'), isNull);
      expect(YouTubeParser.isValidVideoId('short'), isFalse);
    });

    test('4. URL and thumbnail builders', () {
      expect(
        YouTubeParser.buildWatchUrl(canonicalId),
        'https://www.youtube.com/watch?v=$canonicalId',
      );
      expect(
        YouTubeParser.buildThumbnailUrl(canonicalId),
        'https://img.youtube.com/vi/$canonicalId/hqdefault.jpg',
      );
      expect(
        YouTubeParser.buildThumbnailUrl(canonicalId, quality: 'maxresdefault'),
        'https://img.youtube.com/vi/$canonicalId/maxresdefault.jpg',
      );
    });
  });
}
