// ============================================================================
// main.dart — PONTO DE ENTRADA DA APLICAÇÃO
// Responsável por: inicializar o Firebase, registar os Providers (gestão de
// estado), definir o tema e escolher o ecrã inicial através do AuthWrapper
// (login se não há sessão, lista de tarefas se há).
// ============================================================================

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/data_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/weather_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'widgets/common/loading_indicator.dart';

// main é async porque temos de esperar (await) que o Firebase arranque
// antes de mostrar qualquer ecrã que use o Firebase.
void main() async {
  // Garante que o "motor" do Flutter está pronto antes de chamar código
  // nativo (plugins como o Firebase). Obrigatório quando main() tem await.
  WidgetsFlutterBinding.ensureInitialized();

  // Liga a app ao projeto Firebase "task-manager-lf-lr".
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Prepara as notificações locais (lembretes) e pede autorização
  // ao utilizador (obrigatório no Android 13+)
  await NotificationService.instance.init();
  await NotificationService.instance.requestPermission();
  // Push com o Firebase Cloud Messaging
  await NotificationService.instance.initMessaging();

  runApp(
    // MultiProvider: vários providers no TOPO da árvore, por isso TODOS os
    // ecrãs conseguem aceder ao AuthProvider (utilizador com login) e ao
    // DataProvider (tarefas) com context.read / context.watch.
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => AuthProvider()),
        // ProxyProvider: sempre que o AuthProvider muda (login/logout),
        // passa o UID ao DataProvider, que mostra só as tarefas DESSE
        // utilizador (users/{uid}/tasks).
        ChangeNotifierProxyProvider<AuthProvider, DataProvider>(
          create: (context) => DataProvider(),
          update: (context, auth, data) =>
          data!..setUser(auth.user?.uid, email: auth.user?.email),
        ),
        // Definições do utilizador (tema e cidade), guardadas em
        // users/{uid}/settings/preferences
        ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
          create: (context) => SettingsProvider(),
          update: (context, auth, settings) =>
          settings!..setUser(auth.user?.uid),
        ),
        // Tempo (API Open-Meteo) para a cidade escolhida nas definições
        ChangeNotifierProxyProvider<SettingsProvider, WeatherProvider>(
          create: (context) => WeatherProvider(),
          update: (context, settings, weather) => weather!
            ..setLocation(settings.city, settings.latitude, settings.longitude),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

// Widget raiz. É Stateless porque não guarda estado próprio.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // DARK MODE: o tema escolhido nas definições (System / Light / Dark).
    // Quando muda, o MaterialApp redesenha a app inteira com o novo tema
    // (com uma pequena animação de transição).
    final themeMode = context.watch<SettingsProvider>().themeMode;

    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      // Tema claro: todas as cores derivam do índigo (Material 3)
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
      ),
      // Tema escuro: as mesmas cores, versão escura
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
      ),
      home: const AuthWrapper(),
    );
  }
}

// AUTHWRAPPER: ouve o estado da autenticação e escolhe o ecrã.
// Com sessão -> HomeScreen. Sem sessão -> LoginScreen.
// Como a sessão fica guardada, ao reabrir a app entra logo na lista.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  // Guardamos a stream uma vez, para o StreamBuilder não a recriar
  // em cada build.
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();
    _authStream = context.read<AuthProvider>().authStateChanges;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,
      builder: (context, snapshot) {
        // Ainda a verificar se há sessão guardada
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingIndicator());
        }
        if (snapshot.hasData) {
          return HomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
