// ============================================================================
// screens/profile/profile_screen.dart — PERFIL DO UTILIZADOR
// Mostra os dados da conta (nome, email, data de criação) e o botão de
// Sign Out. A foto de perfil entra mais tarde (Storage).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/dialogs.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out?',
    );
    if (!confirmed || !context.mounted) return;

    // Fecha este ecrã e volta ao primeiro (o AuthWrapper),
    // que mostra o LoginScreen quando o utilizador sai
    Navigator.popUntil(context, (route) => route.isFirst);
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const Scaffold();

    final name = user.displayName ?? '';
    final email = user.email ?? '';
    final createdAt = user.metadata.creationTime;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Avatar com a inicial do nome (ou do email)
          CircleAvatar(
            radius: 48,
            child: Text(
              (name.isNotEmpty ? name : email)[0].toUpperCase(),
              style: const TextStyle(fontSize: 36),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name.isNotEmpty ? name : 'No name',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.email),
            title: const Text('Email'),
            subtitle: Text(email),
          ),
          if (createdAt != null)
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Member since'),
              subtitle: Text(formatDate(createdAt)),
            ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
