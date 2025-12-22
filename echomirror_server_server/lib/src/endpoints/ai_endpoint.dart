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

  /// Serialize logs into a detailed text summary for Gemini to reference
  String _serializeLogs(List<LogEntry> logs) {
    if (logs.isEmpty) {
      return 'No logs available yet.';
    }

    final buffer = StringBuffer();
    buffer.writeln(
      '=== DETAILED LOG ENTRIES (Reference these specifically in your responses) ===',
    );
    buffer.writeln('Total logs: ${logs.length}');
    buffer.writeln('');

    // Calculate patterns for context
    final moods = logs
        .where((l) => l.mood != null)
        .map((l) => l.mood!)
        .toList();
    final allHabits = <String>{};
    final notesWithContent = <String>[];

    for (final log in logs) {
      allHabits.addAll(log.habits);
      if (log.notes != null && log.notes!.trim().isNotEmpty) {
        notesWithContent.add(log.notes!);
      }
    }

    if (moods.isNotEmpty) {
      final avgMood = moods.reduce((a, b) => a + b) / moods.length;
      buffer.writeln('MOOD PATTERNS:');
      buffer.writeln('  - Average mood: ${avgMood.toStringAsFixed(1)}/5');
      buffer.writeln(
        '  - Mood range: ${moods.reduce((a, b) => a < b ? a : b)}-${moods.reduce((a, b) => a > b ? a : b)}',
      );
      buffer.writeln('  - Total mood entries: ${moods.length}');
      buffer.writeln('');
    }

    if (allHabits.isNotEmpty) {
      buffer.writeln('HABITS TRACKED:');
      for (final habit in allHabits) {
        final count = logs.where((l) => l.habits.contains(habit)).length;
        buffer.writeln('  - $habit (appears in $count logs)');
      }
      buffer.writeln('');
    }

    buffer.writeln(
      'INDIVIDUAL LOG ENTRIES (Reference these by date in your responses):',
    );
    buffer.writeln('');

    for (var i = 0; i < logs.length; i++) {
      final log = logs[i];
      final dateStr = log.date.toIso8601String().split('T')[0];
      buffer.writeln('Log ${i + 1} - Date: $dateStr');
      if (log.mood != null) {
        buffer.writeln('  Mood: ${log.mood}/5');
      }
      if (log.habits.isNotEmpty) {
        buffer.writeln('  Habits: ${log.habits.join(", ")}');
      }
      if (log.notes != null && log.notes!.isNotEmpty) {
        buffer.writeln('  Notes: "${log.notes}"');
      }
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// Build the prompt for Gemini
  String _buildPrompt(String logSummary) {
    return '''
You are an empathetic AI assistant analyzing daily mood and habit logs. Based on the following logs, provide DETAILED, PERSONALIZED insights in STRICT JSON format.

User's Recent Logs:
$logSummary

CRITICAL REQUIREMENTS - You MUST follow these exactly:

1. PREDICTION (1-Month Forecast):
   - MUST be at least 180 characters long (preferably 200+ for better detail)
   - MUST reference SPECIFIC log entries using phrases like:
     * "I saw you logged [specific habit] on [date]"
     * "I noticed your mood was [X]/5 on [date]"
     * "Your logs show you've been tracking [habit] [X] times"
     * "You've been consistently [specific behavior]"
   - Mention ACTUAL dates, moods, habits, or notes from the logs above
   - Be specific and detailed - avoid generic phrases like "Based on your recent logs" without specifics
   - Example: "I saw you've been consistently logging meditation every morning for the past week, and your mood scores have improved from 3/5 to 4/5. Your notes mention feeling more focused. If you continue this pattern of morning meditation, in one month you'll likely see even more stability in your mood and potentially develop this into a strong daily routine that supports your overall well-being."

2. SUGGESTIONS (2-3 items):
   - Each suggestion MUST be at least 30 characters
   - MUST be context-aware based on ACTUAL patterns in the logs
   - Reference specific habits the user is tracking
   - Be actionable and specific, not generic
   - Example: "Since you've been logging meditation 5 times this week, try pairing it with your morning coffee to create a stronger habit chain."

3. FUTURE LETTER (Message from Future Self):
   - MUST be at least 250 characters long (preferably 300+ for better detail)
   - MUST feel personal and reference SPECIFIC moments from the logs
   - Use phrases like:
     * "Remember when you logged [X] on [date]"
     * "I saw you were working on [specific habit]"
     * "That day when your mood was [X]/5 but you still [did Y]"
   - Reference specific dates, moods, habits, or notes mentioned in the logs
   - Write in first person as the future self
   - Avoid generic motivational phrases - be specific and detailed
   - Example: "Hey! It's me, your future self, writing to you from one month ahead. I remember when you logged that tough day on January 15th where your mood was 2/5, but you still did your exercise habit even though you didn't feel like it. That consistency paid off - look at you now! I saw in your logs that you've been tracking meditation for 8 days straight, and your notes from last week mentioned feeling 'more present.' That's exactly what I needed to see. The future you is grateful for the present you's consistency, especially on those hard days. Keep going!"

CRITICAL: You MUST respond with ONLY valid JSON in this exact format (no markdown, no code blocks, just pure JSON):
{
  "prediction": "Your detailed prediction here (minimum 200 chars, with specific log references)",
  "suggestions": ["Detailed suggestion 1 (min 30 chars)", "Detailed suggestion 2 (min 30 chars)", "Detailed suggestion 3 (min 30 chars)"],
  "futureLetter": "Your detailed personal letter here (minimum 300 chars, referencing specific log moments)"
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
        suggestions:
            (json['suggestions'] as List<dynamic>?)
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
