import 'package:flutter/material.dart';
import '../calls/call_screen.dart';
import '../calls/call_history_screen.dart';
import '../calls/recordings_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String role;

  const DashboardScreen({
    super.key,
    required this.role,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color navy = Color(0xFF174477);
  static const Color background = Color(0xFFF3F6FA);

  int selectedIndex = 0;

  final List<String> pageTitles = [
    'Dashboard',
    'Calling',
    'Call History',
    'Recordings',
    'Settings',
    'Help & Support',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _buildContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (selectedIndex) {
      case 0:
        return SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome, ${widget.role}!',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Here is an overview of your calling activities.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 28),
              _buildStatistics(),
              const SizedBox(height: 32),
              _buildRecentCalls(),
            ],
          ),
        );

      case 1:
        return const CallScreen();

      case 2:
        return const CallHistoryScreen();

      case 3:
        return const RecordingsScreen();

      case 4:
        return _buildSimpleModule(
          Icons.settings,
          'Settings',
          'Manage your account and application preferences here.',
        );

      case 5:
        return _buildSimpleModule(
          Icons.help_outline,
          'Help & Support',
          'Find help and support for using FinXL Calling.',
        );

      default:
        return const Center(child: Text('Page not found'));
    }
  }

  Widget _buildSimpleModule(
    IconData icon,
    String title,
    String description,
  ) {
    return Container(
      width: double.infinity,
      color: background,
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 30),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(icon, size: 55, color: navy),
                const SizedBox(height: 16),
                Text(
                  '$title Module',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'We will build this module step by step.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 240,
      color: navy,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 28,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.call, color: Colors.white, size: 30),
              SizedBox(width: 12),
              Text(
                'FinXL Calling',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 45),

          _menuItem(Icons.dashboard, 'Dashboard', 0),
          _menuItem(Icons.call, 'Calling', 1),
          _menuItem(Icons.history, 'Call History', 2),
          _menuItem(Icons.mic, 'Recordings', 3),
          _menuItem(Icons.settings, 'Settings', 4),

          const Spacer(),
          const Divider(color: Colors.white30),
          _menuItem(Icons.help_outline, 'Help & Support', 5),
        ],
      ),
    );
  }

  Widget _menuItem(IconData icon, String title, int index) {
    final bool selected = selectedIndex == index;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.white, size: 21),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
        ),
        dense: true,
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 76,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        children: [
          Text(
            pageTitles[selectedIndex],
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const Spacer(),
          const Icon(Icons.notifications_none, color: navy),
          const SizedBox(width: 22),
          CircleAvatar(
            backgroundColor: navy,
            child: Text(
              widget.role.isNotEmpty ? widget.role[0] : 'U',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            widget.role,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 18),
          IconButton(
            tooltip: 'Logout',
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.logout, color: navy),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 48) / 4;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _statCard('Total Calls', '128', Icons.call, cardWidth),
            _statCard('Completed', '96', Icons.call_made, cardWidth),
            _statCard('Missed Calls', '12', Icons.call_missed, cardWidth),
            _statCard('Pending', '20', Icons.schedule, cardWidth),
          ],
        );
      },
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    double width,
  ) {
    return Container(
      width: width < 150 ? 150 : width,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: navy, size: 28),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCalls() {
    final calls = [
      ['Rahul Sharma', 'Student', 'Completed', '10:30 AM'],
      ['Priya Patel', 'Student', 'Missed', '11:15 AM'],
      ['Amit Verma', 'Student', 'Completed', '12:00 PM'],
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Calls',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Type')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('Time')),
              ],
              rows: calls.map((call) {
                return DataRow(
                  cells: call.map((value) {
                    return DataCell(Text(value));
                  }).toList(),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
