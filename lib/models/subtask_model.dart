// ============================================================================
// models/subtask_model.dart — SUBTAREFA
// Uma tarefa pode ser dividida em passos mais pequenos (subtarefas).
// As subtarefas ficam guardadas dentro da própria tarefa, num array
// (campo subtasks, como na estrutura do enunciado).
// ============================================================================

class Subtask {
  final String id; // Identifica a subtarefa dentro da lista
  final String title;
  final bool done;

  Subtask({required this.id, required this.title, this.done = false});

  // Map (do Firestore) -> Subtask
  factory Subtask.fromMap(Map<String, dynamic> map) {
    return Subtask(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      done: map['done'] ?? false,
    );
  }

  // Subtask -> Map (para gravar dentro do array)
  Map<String, dynamic> toMap() => {'id': id, 'title': title, 'done': done};

  // Cópia com o estado "feita" alterado (a Subtask também é imutável)
  Subtask copyWith({bool? done}) =>
      Subtask(id: id, title: title, done: done ?? this.done);
}
