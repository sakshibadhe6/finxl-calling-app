import 'dart:async';

import 'package:flutter/material.dart';
import 'call_service.dart';

class CallHistoryScreen extends StatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  State<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends State<CallHistoryScreen> {
  static const Color navy = Color(0xFF174477);

  final TextEditingController searchController = TextEditingController();

  List<CallRecord> _calls = [];
  bool _loading = true;
  String? _error;
  Timer? _debounce;
  Timer? _refreshTimer;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    // Quietly refresh every 10 seconds so pending calls update by themselves.
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _refreshTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final calls = await CallService.fetchCalls(
        limit: 200,
        search: searchController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _calls = calls;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent) _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  String _statusLabel(String s) =>
      s.isEmpty ? '' : s[0].toUpperCase() + s.substring(1);

  Color _statusColor(String s) {
    switch (s) {
      case 'completed':
        return Colors.green.shade700;
      case 'missed':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  String _duration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Call History',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search name or phone number',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _load,
                icon: const Icon(Icons.refresh, color: navy),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _calls.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              const SizedBox(height: 10),
              Text(
                'Could not load calls: $_error\nIs the backend running on port 3001?',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_calls.isEmpty) {
      return const Center(
        child: Text(
          'No calls found.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Student')),
            DataColumn(label: Text('Call Type')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Duration')),
            DataColumn(label: Text('Date')),
          ],
          rows: _calls.map((call) {
            return DataRow(
              cells: [
                DataCell(Text(call.name)),
                DataCell(Text(_statusLabel(call.direction))),
                DataCell(
                  Text(
                    _statusLabel(call.status),
                    style: TextStyle(
                      color: _statusColor(call.status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                DataCell(Text(_duration(call.durationSeconds))),
                DataCell(Text(_date(call.startedAt))),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}