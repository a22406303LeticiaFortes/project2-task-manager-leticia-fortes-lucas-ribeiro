// ============================================================================
// screens/profile/profile_screen.dart — PERFIL DO UTILIZADOR
// Mostra os dados da conta: nome, email (verificado ou não), método de
// login (Email/Password ou Google) e data de criação. Tem o botão de
// Sign Out e a foto de perfil (câmara ou galeria -> Firebase Storage).
// ============================================================================

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_exception.dart';
import '../../utils/helpers.dart';
import '../../widgets/common/dialogs.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // Menu em baixo com as opções da foto: câmara, galeria ou remover
  Future<void> _showPhotoOptions(BuildContext context, bool hasPhoto) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Remove photo'),
                onTap: () => Navigator.pop(context, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    try {
      if (choice == 'remove') {
        await auth.removeProfilePhoto();
        if (context.mounted) showSuccessSnackBar(context, 'Photo removed.');
      } else {
        final changed = await auth.changeProfilePhoto(
          choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        );
        if (changed && context.mounted) {
          showSuccessSnackBar(context, 'Profile photo updated.');
        }
      }
    } on AppException catch (e) {
      if (context.mounted) showErrorDialog(context, e.message);
    }
  }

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

  Future<void> _resendVerification(BuildContext context) async {
    try {
      await context.read<AuthProvider>().sendEmailVerification();
      if (context.mounted) {
        showSuccessSnackBar(context, 'Verification email sent.');
      }
    } catch (e) {
      if (context.mounted) showErrorDialog(context, e.toString());
    }
  }

  // Depois de clicar no link do email, recarrega para ver se já está verificado
  Future<void> _checkVerification(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    await auth.reloadUser();
    if (!context.mounted) return;
    if (auth.user?.emailVerified ?? false) {
      showSuccessSnackBar(context, 'Email verified!');
    } else {
      showErrorDialog(context, 'Your email is not verified yet.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const Scaffold();

    final name = user.displayName ?? '';
    final email = user.email ?? '';
    final createdAt = user.metadata.creationTime;
    final hasPhoto = (user.photoURL ?? '').isNotEmpty;
    final progress = auth.uploadProgress; // null = sem upload

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Avatar: a foto (se existir) ou a inicial do nome/email.
          // O botão da câmara abre as opções da foto.
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundImage: hasPhoto
                      ? NetworkImage(user.photoURL!) // URL do Storage
                      : null,
                  child: hasPhoto
                      ? null
                      : Text(
                          (name.isNotEmpty ? name : email)[0].toUpperCase(),
                          style: const TextStyle(fontSize: 36),
                        ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 18,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt, size: 18),
                      tooltip: 'Change photo',
                      // Desativado enquanto há um upload a decorrer
                      onPressed: progress != null
                          ? null
                          : () => _showPhotoOptions(context, hasPhoto),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Barra de progresso durante o upload da foto
          if (progress != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 4),
            Text(
              'Uploading... ${(progress * 100).toStringAsFixed(0)}%',
              textAlign: TextAlign.center,
            ),
          ],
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
            // Verde se o email está verificado, laranja se não está
            trailing: Icon(
              user.emailVerified ? Icons.verified : Icons.warning_amber,
              color: user.emailVerified ? Colors.green : Colors.orange,
            ),
          ),
          // Só aparece enquanto o email não estiver verificado
          if (!user.emailVerified)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => _resendVerification(context),
                    child: const Text('Resend verification email'),
                  ),
                  TextButton(
                    onPressed: () => _checkVerification(context),
                    child: const Text("I've verified it"),
                  ),
                ],
              ),
            ),
          // Método de login (pedido no enunciado: "auth provider information")
          ListTile(
            leading: const Icon(Icons.login),
            title: const Text('Signed in with'),
            subtitle: Text(auth.providerName),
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
