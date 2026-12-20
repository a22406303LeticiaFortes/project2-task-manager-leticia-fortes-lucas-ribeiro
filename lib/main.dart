// ============================================================================
// main.dart — PONTO DE ENTRADA DA APLICAÇÃO
// Responsável por: inicializar o Firebase, registar o Provider (gestão de
// estado) e definir o tema e o ecrã inicial da app.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/task_provider.dart';
import 'screens/home/home_screen.dart';
import 'providers/auth_provider.dart';

// main é async porque temos de esperar (await) que o Firebase arranque
// antes de mostrar qualquer ecrã que use o Firestore.
void main() async {
  // Garante que o "motor" do Flutter está pronto antes de chamar código
  // nativo (plugins como o Firebase). Obrigatório quando main() tem await.
  WidgetsFlutterBinding.ensureInitialized();

  // Liga a app ao projeto Firebase "task-manager-lf-lr".
  // currentPlatform escolhe automaticamente as credenciais da plataforma
  // (neste projeto só está configurado Android).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    // MultiProvider: vários providers no TOPO da árvore, por isso TODOS os
    // ecrãs conseguem aceder ao AuthProvider (utilizador com login) e ao
    // TaskProvider (tarefas) com context.read / context.watch.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        ChangeNotifierProvider(create: (context) => TaskProvider()),
      ],
      child: MyApp(),
    ),  );
}

// Widget raiz. É Stateless porque não guarda estado próprio:
// o estado das tarefas vive no TaskProvider.
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      // Tema global: todas as cores derivam do índigo (Material 3)
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
      ),
      home: HomeScreen(),
    );
  }
}
