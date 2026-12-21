import 'dart:async';

import 'package:flutter/material.dart';
import 'call_service.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  static const Color navy = Color(0xFF174477);

  final TextEditingController searchController = TextEditingController();

  // Students now come from the backend
  List<StudentRecord> _students = [];
  bool _loadingStudents = true;
  String? _studentsError;
  Timer? _searchDebounce;

  StudentRecord? selectedStudent;
  String callStatus = 'No active call';
  String callType = '';

  bool _calling = false; // true while a call is in progress
  int? _activeCallId;
  Timer? _pollTimer;

  String? _mode; // 'test' or 'live'

  @override
  void initState() {
    super.initState();
    _loadStudents();
    _loadMode();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _searchDebounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  String _cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

  // ------------------------------------------------------------------
  // Students
  // ------------------------------------------------------------------

  Future<void> _loadStudents() async {
    setState(() {
      _loadingStudents = true;
      _studentsError = null;
    });
    try {
      final list = await CallService.fetchStudents(
        search: searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _students = list;
        _loadingStudents = false;
        // keep the selection pointing at fresh data
        if (selectedStudent != null) {
          final match = list.where((s) => s.id == selectedStudent!.id);
          selectedStudent = match.isEmpty ? null : match.first;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingStudents = false;
        _studentsError = _cleanError(e);
      });
    }
  }

  Future<void> _loadMode() async {
    try {
      final mode = await CallService.fetchMode();
      if (!mounted) return;
      setState(() => _mode = mode);
    } catch (_) {
      // banner is optional - ignore errors
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), _loadStudents);
  }

  /// Add (existing == null) or edit a student.
  Future<void> _showStudentDialog({StudentRecord? existing}) async {
    final nameC = TextEditingController(text: existing?.name ?? '');
    final phoneC = TextEditingController(text: existing?.phone ?? '');
    final courseC = TextEditingController(text: existing?.course ?? '');
    String status = existing?.status ?? 'Available';
    String? error;
    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Student' : 'Edit Student'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameC,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneC,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone number',
                    hintText: '98765 43210',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: courseC,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Status:  '),
                    Expanded(
                      child: DropdownButton<String>(
                        value: status,
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(
                            value: 'Available',
                            child: Text('Available'),
                          ),
                          DropdownMenuItem(
                            value: 'Busy',
                            child: Text('Busy'),
                          ),
                        ],
                        onChanged: (v) =>
                            setDialogState(() => status = v ?? status),
                      ),
                    ),
                  ],
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        if (existing == null) {
                          await CallService.addStudent(
                            name: nameC.text,
                            phone: phoneC.text,
                            course: courseC.text,
                            status: status,
                          );
                        } else {
                          await CallService.updateStudent(
                            existing.id,
                            name: nameC.text,
                            phone: phoneC.text,
                            course: courseC.text,
                            status: status,
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          error = _cleanError(e);
                        });
                      }
                    },
              child: Text(existing == null ? 'Add' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      _showMessage(existing == null ? 'Student added' : 'Student updated');
      await _loadStudents();
    }
  }

  Future<void> _confirmDelete(StudentRecord s) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text(
          'Delete ${s.name}? Their past calls stay in Call History.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await CallService.deleteStudent(s.id);
      if (selectedStudent?.id == s.id) {
        setState(() {
          selectedStudent = null;
          callStatus = 'No active call';
        });
      }
      _showMessage('Student deleted');
      await _loadStudents();
    } catch (e) {
      _showMessage(_cleanError(e));
    }
  }

  // ------------------------------------------------------------------
  // Calling
  // ------------------------------------------------------------------

  /// Exotel rings the AGENT's phone first, so we need the agent's number.
  /// Asks for it once and saves it.
  Future<bool> _ensureMyPhone() async {
    try {
      final existing = await CallService.fetchMyPhone();
      if (existing != null && existing.isNotEmpty) return true;
    } catch (e) {
      _showMessage('Could not reach the server: ${_cleanError(e)}');
      return false;
    }
    if (!mounted) return false;

    final controller = TextEditingController();
    final phone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your phone number'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Exotel calls your phone first, then connects the student. '
              'Enter the number you will answer the call on.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.phone,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: '98765 43210',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save & Call'),
          ),
        ],
      ),
    );

    if (phone == null || phone.isEmpty) return false;
    try {
      await CallService.saveMyPhone(phone);
      return true;
    } catch (e) {
      _showMessage(_cleanError(e));
      return false;
    }
  }

  Future<void> startCall(String type) async {
    final student = selectedStudent;
    if (student == null) {
      _showMessage('Please select a student first.');
      return;
    }
    if (type == 'Video') {
      _showMessage('Video calls are not available yet. Please use Audio Call.');
      return;
    }
    if (_calling) return;

    final hasPhone = await _ensureMyPhone();
    if (!hasPhone || !mounted) return;

    setState(() {
      _calling = true;
      callType = type;
      callStatus = 'Starting call to ${student.name}...';
    });

    try {
      final call = await CallService.startCall(
        studentPhone: student.phone,
        studentName: student.name,
        studentId: student.id,
      );
      if (!mounted) return;
      setState(() {
        _activeCallId = call.id;
        callStatus =
            'Calling... Your phone will ring first. Pick up and we will connect ${student.name}.';
      });
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _calling = false;
        callType = '';
        callStatus = 'Could not start call: ${_cleanError(e)}';
      });
    }
  }

  /// Checks every few seconds whether the call has finished.
  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      final id = _activeCallId;
      if (id == null) return;
      try {
        final calls = await CallService.fetchCalls(limit: 20);
        if (!mounted) return;
        final match = calls.where((c) => c.id == id);
        if (match.isEmpty) return;
        final call = match.first;
        if (call.status == 'pending') return;

        _pollTimer?.cancel();
        setState(() {
          _calling = false;
          callType = '';
          _activeCallId = null;
          callStatus = call.status == 'completed'
              ? 'Call completed (${call.durationText}). Saved in Call History.'
              : 'Call not connected (missed or no answer). Saved in Call History.';
        });
        _loadStudents(); // refresh call counts
      } catch (_) {
        // network hiccup - try again on the next tick
      }
    });
  }

  /// Hanging up happens on the phone itself. This just clears the panel.
  void dismissCall() {
    _pollTimer?.cancel();
    setState(() {
      _calling = false;
      callType = '';
      _activeCallId = null;
      callStatus = 'Panel cleared. The call is still tracked in Call History.';
    });
  }

  // ------------------------------------------------------------------
  // UI
  // ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF3F6FA),
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Calling Centre',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Search and select a student to initiate a call.',
            style: TextStyle(color: Colors.grey),
          ),
          if (_mode != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _mode == 'live'
                    ? const Color(0xFFE6F4EA)
                    : const Color(0xFFFFF4E0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _mode == 'live'
                    ? 'LIVE MODE: calls go through Exotel and real phones will ring.'
                    : 'TEST MODE: calls are simulated and no real phone will ring. '
                        'Connect Exotel on the backend to make real calls.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _mode == 'live'
                      ? Colors.green.shade800
                      : Colors.orange.shade900,
                ),
              ),
            ),
          ],
          const SizedBox(height: 25),

          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _buildStudentList(),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 2,
                  child: _buildCallPanel(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentListBody() {
    if (_loadingStudents && _students.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_studentsError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 36),
            const SizedBox(height: 8),
            Text(
              'Could not load students: $_studentsError\nIs the backend running on port 3001?',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            TextButton(onPressed: _loadStudents, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_students.isEmpty) {
      return const Center(
        child: Text(
          'No students found. Click "Add Student" to add one.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return ListView(
      children: _students.map((student) {
        final isSelected = selectedStudent?.id == student.id;

        return Card(
          elevation: 0,
          color: isSelected ? const Color(0xFFEAF1F9) : Colors.white,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFEAF1F9),
              child: Icon(Icons.person, color: navy),
            ),
            title: Text(
              student.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${student.phoneDisplay}\n${student.course}',
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  student.status,
                  style: TextStyle(
                    fontSize: 11,
                    color: student.status == 'Available'
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showStudentDialog(existing: student);
                    } else if (value == 'delete') {
                      _confirmDelete(student);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
            onTap: _calling
                ? null // don't change student during a call
                : () {
                    setState(() {
                      selectedStudent = student;
                      callStatus = 'Student selected';
                      callType = '';
                    });
                  },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStudentList() {
    return Container(
      padding: const EdgeInsets.all(20),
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
                'Select Student',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showStudentDialog(),
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text('Add Student'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          TextField(
            controller: searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search name, phone number or course',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),

          const SizedBox(height: 15),

          Expanded(child: _buildStudentListBody()),
        ],
      ),
    );
  }

  Widget _buildCallPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Call Panel',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 18),

            Center(
              child: CircleAvatar(
                radius: 34,
                backgroundColor: const Color(0xFFEAF1F9),
                child: Icon(
                  selectedStudent == null
                      ? Icons.person
                      : Icons.person_outline,
                  size: 38,
                  color: navy,
                ),
              ),
            ),

            const SizedBox(height: 15),

            Center(
              child: Text(
                selectedStudent?.name ?? 'No Student Selected',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Center(
              child: Text(
                selectedStudent?.phoneDisplay ?? 'Select a student to continue',
                style: const TextStyle(color: Colors.grey),
              ),
            ),

            if (selectedStudent != null) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                  '${selectedStudent!.callCount} previous call(s)',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ],

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 15),

            const Text(
              'Call Status',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F6FA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  if (_calling) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      callStatus,
                      style: const TextStyle(color: navy),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (selectedStudent == null || _calling)
                    ? null
                    : () => startCall('Audio'),
                icon: const Icon(Icons.call),
                label: const Text('Audio Call'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(15),
                ),
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: (selectedStudent == null || _calling)
                    ? null
                    : () => startCall('Video'),
                icon: const Icon(Icons.videocam),
                label: const Text('Video Call'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: navy,
                  padding: const EdgeInsets.all(15),
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (_calling)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: dismissCall,
                  icon: const Icon(Icons.close),
                  label: const Text('Clear panel'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(15),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}