import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:serverpod/serverpod.dart';
import '../generated/protocol.dart';

/// Endpoint for AI-powered insights using Gemini
class AiEndpoint extends Endpoint {
  /// Generate AI insights based on recent user logs
  /// 
  /// Analyzes patterns in the logs and generates:
  /// - A prediction about future outcomes
  /// - Actionable habit suggestions
  /// - A motivational letter from "future me"
  Future<AiInsight> generateInsight(
    Session session,
    List<LogEntry> recentLogs,
  ) async {
    try {
      // Fetch API key from environment (Serverpod Cloud injects secrets as environment variables)
      // The secret 'GEMINI_API_KEY' is automatically available as an environment variable
      final apiKey = Platform.environment['GEMINI_API_KEY'];

      // If no API key, return mock data for local testing
      if (apiKey == null || apiKey.isEmpty) {
        session.log(
          '[AiEndpoint] GEMINI_API_KEY not found, returning mock insight',
        );
        return _getMockInsight();
      }

      // Initialize Gemini model
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
      );

      // Serialize recent logs into a clean text summary
      final logSummary = _serializeLogs(recentLogs);

      // Build detailed prompt
      final prompt = _buildPrompt(logSummary);

      // Generate content
      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text;

      if (responseText == null || responseText.isEmpty) {
        session.log('[AiEndpoint] Empty response from Gemini, returning mock');
        return _getMockInsight();
      }

      // Parse JSON response
      final insight = _parseResponse(responseText, session);

      return insight;
    } catch (e, stackTrace) {
      session.log('[AiEndpoint] Error generating insight: $e');
      session.log('[AiEndpoint] Stack trace: $stackTrace');
      
      // Return mock insight on error so app doesn't break
      return _getMockInsight();
    }
  }

  /// Serialize logs into a clean text summary
  String _serializeLogs(List<LogEntry> logs) {
    if (logs.isEmpty) {
      return 'No logs available yet.';
    }

    final buffer = StringBuffer();
    buffer.writeln('Recent Daily Logs:');
    buffer.writeln('');

    for (final log in logs) {
      buffer.writeln('Date: ${log.date.toIso8601String().split('T')[0]}');
      if (log.mood != null) {
        buffer.writeln('Mood: ${log.mood}/5');
      }
      if (log.habits.isNotEmpty) {
        buffer.writeln('Habits: ${log.habits.join(", ")}');
      }
      if (log.notes != null && log.notes!.isNotEmpty) {
        buffer.writeln('Notes: ${log.notes}');
      }
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// Build the prompt for Gemini
  String _buildPrompt(String logSummary) {
    return '''
You are an empathetic AI assistant analyzing daily mood and habit logs. Based on the following logs, provide insights in STRICT JSON format.

User's Recent Logs:
$logSummary

Instructions:
1. Detect patterns in the logs (mood trends, habit consistency, notes themes)
2. Predict a realistic 1-month outcome (positive or negative, but realistic and encouraging)
3. Suggest 1-3 actionable, fun habit tweaks (be specific and motivating)
4. Write a short, empathetic motivational letter from "future me" in first person (100-150 words, warm and personal)

CRITICAL: You MUST respond with ONLY valid JSON in this exact format (no markdown, no code blocks, just pure JSON):
{
  "prediction": "Your prediction text here (2-3 sentences)",
  "suggestions": ["Suggestion 1", "Suggestion 2", "Suggestion 3"],
  "futureLetter": "Your motivational letter here in first person, 100-150 words"
}

Do not include any text before or after the JSON. Only return the JSON object.
''';
  }

  /// Parse the JSON response from Gemini
  AiInsight _parseResponse(String responseText, Session session) {
    try {
      // Clean the response - remove markdown code blocks if present
      String cleanedText = responseText.trim();
      if (cleanedText.startsWith('```json')) {
        cleanedText = cleanedText.substring(7);
      }
      if (cleanedText.startsWith('```')) {
        cleanedText = cleanedText.substring(3);
      }
      if (cleanedText.endsWith('```')) {
        cleanedText = cleanedText.substring(0, cleanedText.length - 3);
      }
      cleanedText = cleanedText.trim();

      // Parse JSON
      final json = jsonDecode(cleanedText) as Map<String, dynamic>;

      return AiInsight(
        prediction: json['prediction'] as String? ?? 'No prediction available.',
        suggestions: (json['suggestions'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        futureLetter: json['futureLetter'] as String? ?? 'No letter available.',
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      session.log('[AiEndpoint] Error parsing response: $e');
      session.log('[AiEndpoint] Response text: $responseText');
      // Return mock on parse error
      return _getMockInsight();
    }
  }

  /// Get a mock insight for local testing or when API key is missing
  AiInsight _getMockInsight() {
    return AiInsight(
      prediction:
          'Based on your recent logs, you\'re building consistent habits! '
          'If you continue this pattern, in one month you\'ll likely see improved mood stability '
          'and stronger habit formation. Keep going!',
      suggestions: [
        'Try adding a 5-minute morning gratitude practice to boost your mood',
        'Pair your existing habits with a fun reward system to maintain motivation',
        'Track one new micro-habit that takes less than 2 minutes to complete',
      ],
      futureLetter:
          'Hey there! It\'s me, your future self, writing to you from one month ahead. '
          'I want you to know how proud I am of the small steps you\'re taking every day. '
          'Those moments you\'re logging? They\'re adding up to something beautiful. '
          'I can see the patterns forming, the habits solidifying, and your mood stabilizing. '
          'Keep trusting the process, keep showing up for yourself, even on the hard days. '
          'You\'ve got this, and I\'m here cheering you on every step of the way. '
          'The future you is grateful for the present you\'s consistency. Keep going!',
      generatedAt: DateTime.now(),
    );
  }
}

