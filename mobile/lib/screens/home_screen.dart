import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/session.dart';
import '../services/api.dart';
import '../services/auth.dart';
import '../services/local_api.dart';
import '../widgets/dialogs.dart';
import 'record_screen.dart';
import 'session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Session> _local = [];
  List<Session> _online = [];
  String? _error;
  bool _working = false;
  bool _loading = Auth.signedIn;

  List<Session> get _sessions =>
      [..._local, ..._online]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final local = await LocalApi.sessions();
    if (!mounted) return;
    setState(() => _local = local);
    if (!Auth.signedIn) return;
    try {
      final online = await Api.sessions();
      if (!mounted) return;
      setState(() {
        _online = online;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _account(String choice) async {
    if (choice == 'privacy') return openPrivacy();
    if (choice == 'delete') {
      if (!await confirm(context, 'Delete your account and all your online sessions? This cannot be undone.')) return;
      try {
        await Api.deleteAccountData();
        await Auth.disconnect();
      } catch (error) {
        if (mounted) toast(context, '$error');
        return;
      }
    }
    if (choice == 'sign_out') await Auth.signOut();
    widget.onSignIn();
  }

  Future<void> _record() async {
    final path = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const RecordScreen()),
    );
    if (path == null) return;
    final today = DateTime.now().toString().split(' ').first;
    await _upload(path, 'Lecture $today', deleteAfter: true);
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    final file = result?.files.single;
    if (file == null || file.path == null) return;
    await _upload(file.path!, file.name.replaceAll(RegExp(r'\.[^.]+$'), ''));
  }

  Future<void> _upload(String path, String suggestedTitle, {bool deleteAfter = false}) async {
    if (!mounted) return;
    final answer = await askText(context, title: 'Session title', initial: suggestedTitle) ?? '';
    if (!mounted || answer.isEmpty && !deleteAfter) return;
    final title = answer.isEmpty ? suggestedTitle : answer;
    setState(() => _working = true);
    var session = await LocalApi.add(title, path);
    if (deleteAfter) File(path).delete().ignore();
    if (Auth.signedIn) {
      try {
        session = await Api.transcribe(session.id);
      } catch (error) {
        if (mounted) toast(context, 'Saved on this phone. $error');
      }
    }
    if (!mounted) return;
    setState(() => _working = false);
    await _open(session.id);
  }

  Future<void> _open(int id) async {
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => SessionScreen(id: id)));
    await _refresh();
  }

  Future<void> _delete(Session session) async {
    if (!await confirm(context, 'Delete "${session.title}" and its audio?')) return;
    try {
      await Api.delete(session.id);
      await _refresh();
    } catch (error) {
      if (mounted) toast(context, '$error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ListenAI'),
        actions: [
          if (Auth.enabled)
            PopupMenuButton<String>(
              icon: const Icon(Icons.account_circle_outlined),
              tooltip: 'Account',
              onSelected: _account,
              itemBuilder: (_) => [
                if (Auth.signedIn) ...const [
                  PopupMenuItem(value: 'sign_out', child: Text('Sign out')),
                  PopupMenuItem(value: 'delete', child: Text('Delete my account and data')),
                ] else
                  const PopupMenuItem(value: 'sign_in', child: Text('Sign in')),
                const PopupMenuItem(value: 'privacy', child: Text('Privacy policy')),
              ],
            ),
        ],
        bottom: _working || _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: RefreshIndicator(onRefresh: _refresh, child: _body()),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _working ? null : _record,
                  icon: const Icon(Icons.mic),
                  label: const Text('Record'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _working ? null : _import,
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload audio'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_sessions.isEmpty && _loading) return _message('Loading your sessions...');
    if (_sessions.isEmpty && _error != null) return _message(_error!);
    if (_sessions.isEmpty) return _message('No sessions yet. Record or upload a lecture to begin.');
    return ListView(
      children: [
        if (_error != null)
          ListTile(leading: const Icon(Icons.cloud_off), title: Text(_error!)),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Recent sessions'),
        ),
        for (final session in _sessions)
          ListTile(
            leading: const Icon(Icons.graphic_eq),
            title: Text(session.title),
            subtitle: Text('${session.date} · ${session.statusLabel}${LocalApi.owns(session.id) ? ' · On this phone' : ''}'),
            trailing: IconButton(
              onPressed: () => _delete(session),
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete',
            ),
            onTap: () => _open(session.id),
          ),
      ],
    );
  }

  Widget _message(String text) => ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(text, textAlign: TextAlign.center),
          ),
        ],
      );
}
