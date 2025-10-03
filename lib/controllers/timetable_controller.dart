import 'package:flutter/material.dart';
import '../models/timetable.dart';
import '../services/api_service.dart';

class TimetableController extends ChangeNotifier {
  List<Timetable> _allTimetables = [];
  Map<int, List<Timetable>> _timetablesByDay = {};
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Timetable> get allTimetables => _allTimetables;
  Map<int, List<Timetable>> get timetablesByDay => _timetablesByDay;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Get timetables for a specific day (0-6, where 0 is Sunday)
  List<Timetable> getTimetablesForDay(int dayOfWeek) {
    return _timetablesByDay[dayOfWeek] ?? [];
  }

  // Get all timetables grouped by day
  Map<String, List<Timetable>> getTimetablesGroupedByDayName() {
    final Map<String, List<Timetable>> grouped = {};
    const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    
    for (int day = 0; day < 7; day++) {
      final dayName = dayNames[day];
      final timetables = getTimetablesForDay(day);
      if (timetables.isNotEmpty) {
        grouped[dayName] = timetables;
      }
    }
    
    return grouped;
  }

  // Load all timetables
  Future<void> loadTimetables() async {
    _setLoading(true);
    _error = null;
    
    try {
      _allTimetables = await ApiService.getTimetables();
      _organizeTimetablesByDay();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Load timetables for a specific day
  Future<void> loadTimetablesForDay(int dayOfWeek) async {
    _setLoading(true);
    _error = null;
    
    try {
      // First load all timetables if not already loaded
      if (_allTimetables.isEmpty) {
        await loadTimetables();
      }
      
      // Filter for the specific day
      final dayTimetables = _allTimetables.where((t) => t.dayOfWeek == dayOfWeek).toList();
      _timetablesByDay[dayOfWeek] = dayTimetables;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Load today's timetables
  Future<void> loadTodayTimetables() async {
    final today = DateTime.now().weekday % 7; // Convert to 0-6 format (Sunday = 0)
    await loadTimetablesForDay(today);
  }

  // Load this week's timetables
  Future<void> loadWeekTimetables() async {
    _setLoading(true);
    _error = null;
    
    try {
      _allTimetables = await ApiService.getTimetables();
      _organizeTimetablesByDay();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  // Organize timetables by day
  void _organizeTimetablesByDay() {
    _timetablesByDay.clear();
    
    for (final timetable in _allTimetables) {
      if (!_timetablesByDay.containsKey(timetable.dayOfWeek)) {
        _timetablesByDay[timetable.dayOfWeek] = [];
      }
      _timetablesByDay[timetable.dayOfWeek]!.add(timetable);
    }
    
    // Sort timetables by start time within each day
    for (final day in _timetablesByDay.keys) {
      _timetablesByDay[day]!.sort((a, b) => a.startTime.compareTo(b.startTime));
    }
  }

  // Get active timetables only
  List<Timetable> getActiveTimetables() {
    return _allTimetables.where((t) => t.isActive).toList();
  }

  // Get active timetables for a specific day
  List<Timetable> getActiveTimetablesForDay(int dayOfWeek) {
    return getTimetablesForDay(dayOfWeek).where((t) => t.isActive).toList();
  }

  // Search timetables by subject
  List<Timetable> searchTimetables(String query) {
    if (query.isEmpty) return _allTimetables;
    
    return _allTimetables.where((t) => 
      t.subject.toLowerCase().contains(query.toLowerCase()) ||
      t.room.toLowerCase().contains(query.toLowerCase())
    ).toList();
  }

  // Get timetables for a specific time range
  List<Timetable> getTimetablesInTimeRange(String startTime, String endTime) {
    return _allTimetables.where((t) => 
      t.startTime.compareTo(startTime) >= 0 && 
      t.endTime.compareTo(endTime) <= 0
    ).toList();
  }

  // Clear all data
  void clear() {
    _allTimetables.clear();
    _timetablesByDay.clear();
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Get day name from day of week
  String getDayName(int dayOfWeek) {
    const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
    return dayNames[dayOfWeek];
  }

  // Get current day of week (0-6, Sunday = 0)
  int getCurrentDayOfWeek() {
    return DateTime.now().weekday % 7;
  }

  // Get next class for today
  Timetable? getNextClassToday() {
    final today = getCurrentDayOfWeek();
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:00';
    
    final todayClasses = getActiveTimetablesForDay(today);
    for (final timetable in todayClasses) {
      if (timetable.startTime.compareTo(currentTime) > 0) {
        return timetable;
      }
    }
    
    return null;
  }

  // Get current class (if any)
  Timetable? getCurrentClass() {
    final today = getCurrentDayOfWeek();
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:00';
    
    final todayClasses = getActiveTimetablesForDay(today);
    for (final timetable in todayClasses) {
      if (timetable.startTime.compareTo(currentTime) <= 0 && 
          timetable.endTime.compareTo(currentTime) >= 0) {
        return timetable;
      }
    }
    
    return null;
  }
}
