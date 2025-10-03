import 'package:intl/intl.dart';

class TimeUtils {
  /// Parse time string (HH:mm) and create DateTime for today
  static DateTime? parseTimeString(String? timeStr, {String? timezone}) {
    if (timeStr == null || timeStr.isEmpty) {
      return null;
    }
    
    // Clean the time string
    String cleanTimeStr = timeStr.trim();
    
    try {
      // Try to parse as DateTime first (in case it's a full datetime string)
      if (cleanTimeStr.contains('T') || cleanTimeStr.contains(' ') || cleanTimeStr.contains('-')) {
        try {
          final dateTime = DateTime.parse(cleanTimeStr);
          return dateTime;
        } catch (e) {
          // Continue to other parsing methods
        }
      }
      
      // Handle different time formats
      List<String> timeParts;
      
      if (cleanTimeStr.contains(':')) {
        timeParts = cleanTimeStr.split(':');
      } else if (cleanTimeStr.length == 4) {
        // Handle format like "0800"
        timeParts = [cleanTimeStr.substring(0, 2), cleanTimeStr.substring(2)];
      } else if (cleanTimeStr.length == 3) {
        // Handle format like "800" (3 digits)
        timeParts = [cleanTimeStr.substring(0, 1), cleanTimeStr.substring(1)];
      } else if (cleanTimeStr.length == 5 && cleanTimeStr.contains('.')) {
        // Handle format like "08.00"
        timeParts = cleanTimeStr.split('.');
      } else if (cleanTimeStr.length == 6) {
        // Handle format like "080000" (6 digits with seconds)
        timeParts = [cleanTimeStr.substring(0, 2), cleanTimeStr.substring(2, 4)];
      } else {
        return null;
      }
      
      if (timeParts.length != 2) {
        return null;
      }
      
      final hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      
      // Validate hour and minute
      if (hour < 0 || hour > 23) {
        return null;
      }
      if (minute < 0 || minute > 59) {
        return null;
      }
      
      // Create DateTime for today with the specified time
      final now = DateTime.now();
      final result = DateTime(now.year, now.month, now.day, hour, minute);
      
      return result;
    } catch (e) {
      return null;
    }
  }

  /// Calculate time difference and return formatted string
  static String getTimeStatus(String? startTimeStr, String? endTimeStr, {String? timezone}) {
    final startTime = parseTimeString(startTimeStr, timezone: timezone);
    final endTime = parseTimeString(endTimeStr, timezone: timezone);
    
    if (startTime == null || endTime == null) {
      return 'Time not available';
    }
    
    final now = DateTime.now();
    
    if (now.isBefore(startTime)) {
      final diff = startTime.difference(now);
      return _formatTimeDifference(diff, 'Starts in');
    } else if (now.isAfter(startTime) && now.isBefore(endTime)) {
      final diff = endTime.difference(now);
      return _formatTimeDifference(diff, 'Ends in');
    } else if (now.isAfter(endTime)) {
      final diff = now.difference(endTime);
      return _formatTimeDifference(diff, 'Ended');
    }
    
    return 'Time not available';
  }

  /// Format time difference into readable string
  static String _formatTimeDifference(Duration diff, String prefix) {
    final totalMinutes = diff.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    
    if (hours > 0) {
      if (minutes > 0) {
        return '$prefix $hours h $minutes min';
      } else {
        return '$prefix $hours h';
      }
    } else {
      return '$prefix $minutes min';
    }
  }

  /// Check if current time is within class duration
  static bool isClassActive(String? startTimeStr, String? endTimeStr) {
    // Time restrictions removed - always allow attendance signing
    return true;
  }

  /// Check if current time is before class starts
  static bool isClassUpcoming(String? startTimeStr) {
    final startTime = parseTimeString(startTimeStr);
    if (startTime == null) return false;
    
    final now = DateTime.now();
    return now.isBefore(startTime);
  }

  /// Check if class has ended
  static bool isClassEnded(String? endTimeStr) {
    final endTime = parseTimeString(endTimeStr);
    if (endTime == null) return false;
    
    final now = DateTime.now();
    return now.isAfter(endTime);
  }

  /// Get class duration in minutes
  static int getClassDurationMinutes(String? startTimeStr, String? endTimeStr) {
    final startTime = parseTimeString(startTimeStr);
    final endTime = parseTimeString(endTimeStr);
    
    if (startTime == null || endTime == null) return 0;
    
    return endTime.difference(startTime).inMinutes;
  }

  /// Format time string to display format
  static String formatTimeDisplay(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return 'N/A';
    
    try {
      final time = parseTimeString(timeStr);
      if (time == null) return 'N/A';
      
      return DateFormat('HH:mm').format(time);
    } catch (e) {
      return 'N/A';
    }
  }

  /// Get current time status with more detailed information
  static Map<String, dynamic> getDetailedTimeStatus(String? startTimeStr, String? endTimeStr, {String? timezone}) {
    final startTime = parseTimeString(startTimeStr, timezone: timezone);
    final endTime = parseTimeString(endTimeStr, timezone: timezone);
    
    if (startTime == null || endTime == null) {
      return {
        'status': 'unknown',
        'message': 'Time not available',
        'isActive': false,
        'isUpcoming': false,
        'isEnded': false,
        'durationMinutes': 0,
        'remainingMinutes': 0,
      };
    }
    
    final now = DateTime.now();
    final totalDuration = endTime.difference(startTime).inMinutes;
    
    if (now.isBefore(startTime)) {
      final diff = startTime.difference(now);
      return {
        'status': 'upcoming',
        'message': _formatTimeDifference(diff, 'Starts in'),
        'isActive': false,
        'isUpcoming': true,
        'isEnded': false,
        'durationMinutes': totalDuration,
        'remainingMinutes': totalDuration,
      };
    } else if (now.isAfter(startTime) && now.isBefore(endTime)) {
      final diff = endTime.difference(now);
      return {
        'status': 'active',
        'message': _formatTimeDifference(diff, 'Ends in'),
        'isActive': true,
        'isUpcoming': false,
        'isEnded': false,
        'durationMinutes': totalDuration,
        'remainingMinutes': diff.inMinutes,
      };
    } else {
      final diff = now.difference(endTime);
      return {
        'status': 'ended',
        'message': _formatTimeDifference(diff, 'Ended'),
        'isActive': false,
        'isUpcoming': false,
        'isEnded': true,
        'durationMinutes': totalDuration,
        'remainingMinutes': 0,
      };
    }
  }
}
