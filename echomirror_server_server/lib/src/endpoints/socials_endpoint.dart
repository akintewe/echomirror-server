import 'package:serverpod/serverpod.dart';
import 'package:agora_token_service/agora_token_service.dart';
import '../generated/protocol.dart';

/// Socials endpoint for video/voice call sessions
class SocialsEndpoint extends Endpoint {
  // Agora credentials
  static const String _agoraAppId = 'fb3a771dddcf4608a57e419c84193d9c';
  static const String _agoraAppCertificate = '2050f04ed56b495a92bc128bc88237a7';
  
  /// Token expiration time (24 hours)
  static const int _tokenExpirationInSeconds = 24 * 3600;
  /// Get all active video sessions
  Future<List<VideoSession>> getActiveSessions(Session session) async {
    try {
      final sessions = await VideoSession.db.find(
        session,
        where: (t) => t.isActive.equals(true),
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

  /// Get Agora credentials for WebRTC with token generation
  Future<Map<String, String>> getAgoraCredentials(
    Session session,
    String channelName,
    int userId,
  ) async {
    try {
      session.log('Generating Agora token for channel: $channelName, uid: $userId');
      
      // Generate RTC token
      final token = RtcTokenBuilder.build(
        appId: _agoraAppId,
        appCertificate: _agoraAppCertificate,
        channelName: channelName,
        uid: userId.toString(),
        role: RtcRole.publisher, // Publisher role allows both sending and receiving
        expireTimestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000 + _tokenExpirationInSeconds,
      );
      
      session.log('✅ Generated Agora token successfully');
      
      return {
        'appId': _agoraAppId,
        'token': token,
        'channelName': channelName,
        'uid': userId.toString(),
      };
    } catch (e) {
      session.log('❌ Error generating Agora token: $e');
      rethrow;
    }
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
