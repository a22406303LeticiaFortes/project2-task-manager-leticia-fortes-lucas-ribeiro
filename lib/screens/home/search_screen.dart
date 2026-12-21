// ============================================================================
// screens/home/search_screen.dart — PESQUISAR TAREFAS
// Pesquisa as tarefas pelo início do título (ex.: "ent" encontra
// "Entregar Project 2"). A query é feita no Firestore pelo
// FirestoreService.searchItems, através do DataProvider.
// ============================================================================

import 'dart:async'; // Para o Timer (esperar que o utilizador pare de escrever)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/task_model.dart';
import '../../providers/data_provider.dart';
import '../../utils/app_exception.dart';
import '../../widgets/common/dialogs.dart';
import '../../widgets/common/error_widget.dart';
import '../../widgets/specific/task_card.dart';
import '../detail/task_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Task> _results = [];
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // Espera 400 ms depois da última tecla antes de pesquisar
  // (assim não fazemos uma query ao Firestore por cada letra)
  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(text));
  }

  Future<void> _search(String text) async {
    if (text.trim().isEmpty) {
      setState(() {
        _results = [];
        _error = null;
      });
      return;
    }
    setState(() => _isLoading = true);
    try {
      final results = await context.read<DataProvider>().searchItems(text);
      if (!mounted) return;
      setState(() {
        _results = results;
        _error = null;
      });
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggle(Task task) async {
    try {
      await context.read<DataProvider>().toggleComplete(task);
      // Atualiza os resultados para mostrar o novo estado
      await _search(_controller.text);
    } on AppException catch (e) {
      if (mounted) showErrorDialog(context, 'Failed to update task: ${e.message}');
    }
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ErrorView(icon: Icons.cloud_off, message: _error!);
    }
    if (_controller.text.trim().isEmpty) {
      return const ErrorView(
        icon: Icons.search,
        message: 'Type the beginning of a task title.',
      );
    }
    if (_results.isEmpty) {
      return const ErrorView(
        icon: Icons.search_off,
        message: 'No tasks found.',
      );
    }
    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final task = _results[index];
        return TaskCard(
          task: task,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TaskDetailScreen(task: task),
            ),
          ),
          onToggle: () => _toggle(task),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Campo de pesquisa dentro da barra de cima
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onChanged,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: const InputDecoration(
            hintText: 'Search tasks...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }
}
