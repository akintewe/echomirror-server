import 'package:serverpod/serverpod.dart';
import '../generated/protocol.dart';

/// Socials endpoint for video/voice call sessions
class SocialsEndpoint extends Endpoint {
  /// Get all active video sessions
  Future<List<VideoSession>> getActiveSessions(Session session) async {
    try {
      final now = DateTime.now();
      final sessions = await VideoSession.db.find(
        session,
        where: (t) => t.isActive.equals(true) & t.expiresAt > now,
        orderBy: (t) => t.createdAt,
        orderDescending: true,
        limit: 50,
      );
      session.log('Found ${sessions.length} active video sessions');
      return sessions;
    } catch (e) {
      session.log('Error getting active sessions: $e');
      return [];
    }
  }

  /// Create a new video session
  Future<VideoSession> createSession(
    Session session,
    String title,
    String hostId,
    String hostName,
    String? hostAvatarUrl,
    bool isVoiceOnly,
  ) async {
    try {
      final videoSession = VideoSession(
        hostId: hostId,
        hostName: hostName,
        hostAvatarUrl: hostAvatarUrl,
        title: title,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
        participantCount: 1,
        isVideoEnabled: !isVoiceOnly,
        isVoiceOnly: isVoiceOnly,
        isActive: true,
      );
      final insertedSession = await VideoSession.db.insertRow(session, videoSession);
      session.log('Created video session: "$title" by $hostName (ID: ${insertedSession.id})');
      return insertedSession;
    } catch (e) {
      session.log('Error creating video session: $e');
      rethrow;
    }
  }

  /// Join a video session
  Future<bool> joinSession(Session session, int sessionId) async {
    try {
      final videoSession = await VideoSession.db.findById(session, sessionId);
      if (videoSession == null || !videoSession.isActive) return false;
      final now = DateTime.now();
      if (videoSession.expiresAt.isBefore(now)) {
        videoSession.isActive = false;
        await VideoSession.db.updateRow(session, videoSession);
        return false;
      }
      videoSession.participantCount = videoSession.participantCount + 1;
      await VideoSession.db.updateRow(session, videoSession);
      return true;
    } catch (e) {
      session.log('Error joining session: $e');
      return false;
    }
  }

  /// Leave a video session
  Future<void> leaveSession(Session session, int sessionId) async {
    try {
      final videoSession = await VideoSession.db.findById(session, sessionId);
      if (videoSession == null) return;
      videoSession.participantCount = (videoSession.participantCount - 1).clamp(0, double.infinity).toInt();
      if (videoSession.participantCount == 0) {
        videoSession.isActive = false;
      }
      await VideoSession.db.updateRow(session, videoSession);
    } catch (e) {
      session.log('Error leaving session: $e');
      rethrow;
    }
  }

  /// Get session details by ID
  Future<VideoSession?> getSession(Session session, int sessionId) async {
    try {
      final videoSession = await VideoSession.db.findById(session, sessionId);
      if (videoSession != null && !videoSession.isActive) return null;
      final now = DateTime.now();
      if (videoSession != null && videoSession.expiresAt.isBefore(now)) {
        videoSession.isActive = false;
        await VideoSession.db.updateRow(session, videoSession);
        return null;
      }
      return videoSession;
    } catch (e) {
      session.log('Error getting session: $e');
      return null;
    }
  }

  /// Get Agora credentials for WebRTC
  Future<Map<String, String>> getAgoraCredentials(
    Session session,
    String channelName,
    int userId,
  ) async {
    // Access config from production.yaml or development.yaml
    // The config.extra is accessed via session.serverpod.config.extra
    final config = session.serverpod.config;
    final agoraAppId = config.extra?['agoraAppId'] as String?;
    if (agoraAppId == null || agoraAppId.isEmpty) {
      session.log('Agora App ID not configured in server config.');
      throw Exception('Agora App ID is not configured.');
    }
    return {
      'appId': agoraAppId,
      'token': '',
      'channelName': channelName,
      'uid': userId.toString(),
    };
  }

  /// End a session (host only)
  Future<bool> endSession(Session session, int sessionId, String hostId) async {
    try {
      final videoSession = await VideoSession.db.findById(session, sessionId);
      if (videoSession == null || videoSession.hostId != hostId) return false;
      videoSession.isActive = false;
      await VideoSession.db.updateRow(session, videoSession);
      return true;
    } catch (e) {
      session.log('Error ending session: $e');
      return false;
    }
  }
}
