import 'package:flutter/material.dart';
import '../models/staff.dart';
import '../models/timetable.dart';
import '../services/api_service.dart';
import 'timetable_form_screen.dart';

class StaffDashboardScreen extends StatefulWidget {
  final Staff staff;

  const StaffDashboardScreen({Key? key, required this.staff}) : super(key: key);

  @override
  _StaffDashboardScreenState createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  List<Timetable> _timetables = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTimetables();
  }

  Future<void> _loadTimetables() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final timetables = await ApiService.getTimetables();
      setState(() {
        _timetables = timetables;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load timetables: ${e.toString()}';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteTimetable(Timetable timetable) async {
    try {
      await ApiService.deleteTimetable(timetable.id);
      _loadTimetables();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timetable deleted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete timetable: ${e.toString()}')),
      );
    }
  }

  Future<void> _logout() async {
    try {
      await ApiService.staffLogout();
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to logout: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadTimetables,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadTimetables,
                  child: ListView.builder(
                    itemCount: _timetables.length,
                    itemBuilder: (context, index) {
                      final timetable = _timetables[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          title: Text(timetable.subject),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${timetable.dayName}, ${timetable.startTime} - ${timetable.endTime}',
                              ),
                              Text('Room: ${timetable.room}'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                onPressed: () async {
                                  final updated = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TimetableFormScreen(
                                        timetable: timetable,
                                      ),
                                    ),
                                  );
                                  if (updated == true) {
                                    _loadTimetables();
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete),
                                onPressed: () => showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Delete Timetable'),
                                    content: const Text(
                                      'Are you sure you want to delete this timetable?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          _deleteTimetable(timetable);
                                        },
                                        child: const Text(
                                          'Delete',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => const TimetableFormScreen(),
            ),
          );
          if (created == true) {
            _loadTimetables();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
} 