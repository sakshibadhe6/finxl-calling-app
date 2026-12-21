import 'dart:async';

import 'package:flutter/material.dart';
import '../calls/call_screen.dart';
import '../calls/call_history_screen.dart';
import '../calls/recordings_screen.dart';
import '../calls/call_service.dart';
import '../chat/chat_screen.dart';
import '../chat/chat_service.dart';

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

  // Real data from the backend
  CallStats? _stats;
  List<CallRecord> _recentCalls = [];
  bool _loading = true;
  String? _error;
  Timer? _refreshTimer;
  Timer? _unreadTimer;
  int _unread = 0; // unread chat messages (sidebar badge)

  final List<String> pageTitles = [
    'Dashboard',
    'Calling',
    'Call History',
    'Recordings',
    'Settings',
    'Help & Support',
    'Messages',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadUnread();
    _unreadTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadUnread(),
    );
    // Refresh every 10 seconds while the Dashboard tab is open,
    // so Pending calls turn into Completed / Missed by themselves.
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (selectedIndex == 0) _loadData(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _unreadTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUnread() async {
    try {
      final n = await ChatService.fetchUnreadCount();
      if (!mounted) return;
      if (n != _unread) setState(() => _unread = n);
    } catch (_) {
      // badge is optional - ignore errors
    }
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final stats = await CallService.fetchStats();
      final calls = await CallService.fetchCalls(limit: 5);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _recentCalls = calls;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) {
          _error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  String _statusLabel(String status) =>
      status.isEmpty ? '' : status[0].toUpperCase() + status.substring(1);

  Color _statusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green.shade700;
      case 'missed':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  String _formatTime(DateTime d) {
    final now = DateTime.now();
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    final sameDay =
        d.year == now.year && d.month == now.month && d.day == now.day;
    if (sameDay) return '$hour:$minute $ampm';
    return '${d.day}/${d.month} $hour:$minute $ampm';
  }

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

      case 6:
        return const ChatScreen();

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
          _menuItem(Icons.chat_bubble_outline, 'Messages', 6),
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
        trailing: (index == 6 && _unread > 0)
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _unread > 99 ? '99+' : '$_unread',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : null,
        onTap: () {
          setState(() {
            selectedIndex = index;
          });
          // Coming back to the Dashboard? Load fresh numbers.
          if (index == 0) _loadData(silent: true);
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
    final s = _stats;
    String show(int? v) => (s == null || _loading) ? '-' : '$v';

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 48) / 4;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _statCard('Total Calls', show(s?.total), Icons.call, cardWidth),
            _statCard(
                'Completed', show(s?.completed), Icons.call_made, cardWidth),
            _statCard('Missed Calls', show(s?.missed), Icons.call_missed,
                cardWidth),
            _statCard('Pending', show(s?.pending), Icons.schedule, cardWidth),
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
    Widget body;

    if (_loading && _recentCalls.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (_error != null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Could not load calls: $_error\nIs the backend running on port 3001?',
                style: const TextStyle(color: Colors.red),
              ),
            ),
            TextButton(
              onPressed: _loadData,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    } else if (_recentCalls.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'No calls yet. Calls you make will appear here.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    } else {
      body = SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Type')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Time')),
            DataColumn(label: Text('Duration')),
          ],
          rows: _recentCalls.map((call) {
            return DataRow(
              cells: [
                DataCell(Text(call.name)),
                DataCell(Text(call.type)),
                DataCell(
                  Text(
                    _statusLabel(call.status),
                    style: TextStyle(
                      color: _statusColor(call.status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DataCell(Text(_formatTime(call.startedAt))),
                DataCell(Text(call.durationText)),
              ],
            );
          }).toList(),
        ),
      );
    }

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
          Row(
            children: [
              const Text(
                'Recent Calls',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadData,
                icon: const Icon(Icons.refresh, color: navy),
              ),
            ],
          ),
          const SizedBox(height: 12),
          body,
        ],
      ),
    );
  }
}