import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/timetable_controller.dart';
import '../models/timetable.dart';
import 'package:intl/intl.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
    
    // Set initial tab to today
    final today = DateTime.now().weekday % 7; // Convert to 0-6 format
    _tabController.index = today;
    
    // Load timetables
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableController>().loadWeekTimetables();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Schedule'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Sun'),
            Tab(text: 'Mon'),
            Tab(text: 'Tue'),
            Tab(text: 'Wed'),
            Tab(text: 'Thu'),
            Tab(text: 'Fri'),
            Tab(text: 'Sat'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearch(
                context: context,
                delegate: TimetableSearchDelegate(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<TimetableController>().loadWeekTimetables();
            },
          ),
        ],
      ),
      body: Consumer<TimetableController>(
        builder: (context, controller, child) {
          if (controller.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (controller.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Colors.red[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading timetable',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    controller.error!,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      controller.loadWeekTimetables();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return TabBarView(
            controller: _tabController,
            children: List.generate(7, (index) {
              return _buildDayTimetable(context, controller, index);
            }),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showTodayClasses(context);
        },
        child: const Icon(Icons.today),
        tooltip: 'Today\'s Classes',
      ),
    );
  }

  Widget _buildDayTimetable(BuildContext context, TimetableController controller, int dayOfWeek) {
    final dayTimetables = controller.getTimetablesForDay(dayOfWeek);
    final dayName = controller.getDayName(dayOfWeek);
    final isToday = dayOfWeek == controller.getCurrentDayOfWeek();

    return Column(
      children: [
        // Day header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isToday 
                ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                : Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isToday ? Icons.today : Icons.calendar_today,
                color: isToday 
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
              const SizedBox(width: 8),
              Text(
                dayName,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: isToday 
                      ? Theme.of(context).colorScheme.primary
                      : null,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (isToday) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'TODAY',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '${dayTimetables.length} classes',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        
        // Classes list
        Expanded(
          child: dayTimetables.isEmpty
              ? _buildEmptyState(context, dayName)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: dayTimetables.length,
                  itemBuilder: (context, index) {
                    final timetable = dayTimetables[index];
                    return _buildTimetableCard(context, timetable, isToday);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, String dayName) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No classes on $dayName',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Enjoy your free time!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimetableCard(BuildContext context, Timetable timetable, bool isToday) {
    final now = DateTime.now();
    final currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:00';
    
    // Check if this is the current class
    final isCurrentClass = isToday && 
        timetable.startTime.compareTo(currentTime) <= 0 && 
        timetable.endTime.compareTo(currentTime) >= 0;
    
    // Check if this is the next class
    final isNextClass = isToday && 
        timetable.startTime.compareTo(currentTime) > 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isCurrentClass ? 4 : 2,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: isCurrentClass 
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isCurrentClass 
                  ? Theme.of(context).colorScheme.primary
                  : isNextClass
                      ? Theme.of(context).colorScheme.primary.withOpacity(0.7)
                      : Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  timetable.startTime.substring(0, 5),
                  style: TextStyle(
                    color: isCurrentClass || isNextClass
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  timetable.endTime.substring(0, 5),
                  style: TextStyle(
                    color: isCurrentClass || isNextClass
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  timetable.subject,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: isCurrentClass ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              if (isCurrentClass) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'NOW',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ] else if (isNextClass) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'NEXT',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    timetable.room,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${timetable.startTime.substring(0, 5)} - ${timetable.endTime.substring(0, 5)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              if (!timetable.isActive) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Inactive',
                    style: TextStyle(
                      color: Colors.orange[800],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              _showTimetableDetails(context, timetable);
            },
          ),
        ),
      ),
    );
  }

  void _showTodayClasses(BuildContext context) {
    final controller = context.read<TimetableController>();
    final today = controller.getCurrentDayOfWeek();
    final todayClasses = controller.getTimetablesForDay(today);
    final currentClass = controller.getCurrentClass();
    final nextClass = controller.getNextClassToday();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Today\'s Classes'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (currentClass != null) ...[
                _buildQuickClassInfo(context, currentClass, 'Current Class', Colors.green),
                const SizedBox(height: 12),
              ],
              if (nextClass != null) ...[
                _buildQuickClassInfo(context, nextClass, 'Next Class', Colors.blue),
                const SizedBox(height: 12),
              ],
              Text(
                'Total: ${todayClasses.length} classes',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _tabController.animateTo(today);
            },
            child: const Text('View Schedule'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickClassInfo(BuildContext context, Timetable timetable, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            timetable.subject,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${timetable.startTime.substring(0, 5)} - ${timetable.endTime.substring(0, 5)}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            timetable.room,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  void _showTimetableDetails(BuildContext context, Timetable timetable) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(timetable.subject),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow(context, Icons.schedule, 'Time', 
                '${timetable.startTime.substring(0, 5)} - ${timetable.endTime.substring(0, 5)}'),
            _buildDetailRow(context, Icons.location_on, 'Room', timetable.room),
            _buildDetailRow(context, Icons.calendar_today, 'Day', timetable.dayName),
            _buildDetailRow(context, Icons.school, 'Semester', timetable.semester),
            _buildDetailRow(context, Icons.date_range, 'Academic Year', timetable.academicYear),
            _buildDetailRow(context, Icons.timer, 'Tolerance', '${timetable.toleranceMinutes} minutes'),
            _buildDetailRow(context, Icons.info, 'Status', 
                timetable.isActive ? 'Active' : 'Inactive'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class TimetableSearchDelegate extends SearchDelegate<String> {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, '');
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return Consumer<TimetableController>(
      builder: (context, controller, child) {
        final results = controller.searchTimetables(query);
        
        if (results.isEmpty) {
          return const Center(
            child: Text('No classes found'),
          );
        }

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final timetable = results[index];
            return ListTile(
              leading: CircleAvatar(
                child: Text(timetable.dayName[0]),
              ),
              title: Text(timetable.subject),
              subtitle: Text('${timetable.dayName} - ${timetable.startTime.substring(0, 5)} - ${timetable.room}'),
              onTap: () {
                close(context, timetable.subject);
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return Consumer<TimetableController>(
      builder: (context, controller, child) {
        final suggestions = controller.searchTimetables(query);
        
        return ListView.builder(
          itemCount: suggestions.length,
          itemBuilder: (context, index) {
            final timetable = suggestions[index];
            return ListTile(
              leading: CircleAvatar(
                child: Text(timetable.dayName[0]),
              ),
              title: Text(timetable.subject),
              subtitle: Text('${timetable.dayName} - ${timetable.startTime.substring(0, 5)} - ${timetable.room}'),
              onTap: () {
                query = timetable.subject;
                showResults(context);
              },
            );
          },
        );
      },
    );
  }
}
