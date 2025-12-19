import 'dart:async';
import 'dart:typed_data';
import 'package:serverpod/serverpod.dart';
import '../generated/protocol.dart';

/// Global Mirror endpoint for anonymous mood sharing and videos
class GlobalEndpoint extends Endpoint {
  /// Stream mood pins in real-time (every 5 seconds)
  Stream<List<MoodPin>> streamMoodPins(Session session) async* {
    while (true) {
      try {
        // Get recent mood pins (last 24 hours)
        final cutoff = DateTime.now().subtract(const Duration(hours: 24));
        final pins = await MoodPin.db.find(
          session,
          where: (t) => t.timestamp > cutoff,
          orderBy: (t) => t.timestamp,
          orderDescending: true,
          limit: 1000,
        );
        
        yield pins;
        await Future.delayed(const Duration(seconds: 5));
      } catch (e) {
        session.log('Error streaming mood pins: $e');
        yield [];
      }
    }
  }

  /// Add a new mood pin (anonymized)
  Future<bool> addMoodPin(
    Session session,
    String sentiment,
    double latitude,
    double longitude,
  ) async {
    try {
      // Anonymize: round to 0.1 degrees (~11km precision)
      final gridLat = (latitude * 10).round() / 10;
      final gridLon = (longitude * 10).round() / 10;
      
      final pin = MoodPin(
        sentiment: sentiment,
        gridLat: gridLat,
        gridLon: gridLon,
        timestamp: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );
      
      await MoodPin.db.insertRow(session, pin);
      session.log('Added mood pin: $sentiment at ($gridLat, $gridLon)');
      return true;
    } catch (e) {
      session.log('Error adding mood pin: $e');
      return false;
    }
  }

  /// Upload video and create post
  Future<String?> uploadVideo(
    Session session,
    ByteData videoData,
    String moodTag,
  ) async {
    try {
      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filename = 'mood_video_$timestamp.mp4';
      
      // Upload to Serverpod file storage
      final bytes = videoData.buffer.asUint8List();
      await session.storage.storeFile(
        storageId: 'public',
        path: 'videos/$filename',
        byteData: ByteData.view(bytes.buffer),
      );
      
      // Get public URL
      final videoUrlUri = await session.storage.getPublicUrl(
        storageId: 'public',
        path: 'videos/$filename',
      );
      
      if (videoUrlUri == null) {
        session.log('Error: Could not generate public URL for video');
        return null;
      }
      
      final videoUrl = videoUrlUri.toString();
      
      // Create video post
      final post = VideoPost(
        videoUrl: videoUrl,
        moodTag: moodTag,
        timestamp: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 24)),
      );
      
      await VideoPost.db.insertRow(session, post);
      session.log('Uploaded video: $moodTag, URL: $videoUrl');
      return videoUrl;
    } catch (e) {
      session.log('Error uploading video: $e');
      return null;
    }
  }

  /// Get video feed (paginated)
  Future<List<VideoPost>> getVideoFeed(
    Session session,
    int offset,
    int limit,
  ) async {
    try {
      final now = DateTime.now();
      final posts = await VideoPost.db.find(
        session,
        where: (t) => t.expiresAt > now,
        orderBy: (t) => t.timestamp,
        orderDescending: true,
        offset: offset,
        limit: limit,
      );
      
      session.log('Retrieved ${posts.length} videos (offset: $offset, limit: $limit)');
      return posts;
    } catch (e) {
      session.log('Error getting video feed: $e');
      return [];
    }
  }

  /// Get mood statistics for analytics (optional)
  Future<Map<String, int>> getMoodStatistics(Session session) async {
    try {
      final cutoff = DateTime.now().subtract(const Duration(hours: 24));
      final pins = await MoodPin.db.find(
        session,
        where: (t) => t.timestamp > cutoff,
      );

      // Count by sentiment
      final stats = <String, int>{};
      for (final pin in pins) {
        stats[pin.sentiment] = (stats[pin.sentiment] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      session.log('Error getting mood statistics: $e');
      return {};
    }
  }
}
