import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whats_in_store_app/controllers/auth_controller.dart'
    show validateUsername;
import 'package:whats_in_store_app/providers/user_provider.dart';
import 'package:whats_in_store_app/theme.dart';

/// The signed-in person: their name, email, editing the username, signing out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: Avatar(name: user.username, size: 88)),
          const SizedBox(height: 14),
          Text(
            user.username ?? 'No username yet',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
          if (user.email case final email?)
            Text(
              email,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
            ),
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed: () => showEditUsernameDialog(context),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit username'),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: AppColors.roseInk),
            onPressed: () => user.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
        ],
      ),
    );
  }
}

/// A round badge with the first letter of the person's name.
class Avatar extends StatelessWidget {
  final String? name;
  final double size;

  const Avatar({required this.name, this.size = 36, super.key});

  @override
  Widget build(BuildContext context) {
    final trimmed = name?.trim() ?? '';
    final letter = trimmed.isEmpty ? '?' : trimmed.characters.first;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        letter.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.45,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

void showEditUsernameDialog(BuildContext context) {
  final userProvider = Provider.of<UserProvider>(context, listen: false);
  showDialog(
    context: context,
    builder: (BuildContext context) => _EditUsernameDialog(userProvider),
  );
}

class _EditUsernameDialog extends StatefulWidget {
  const _EditUsernameDialog(this.userProvider);

  final UserProvider userProvider;

  @override
  State<_EditUsernameDialog> createState() => _EditUsernameDialogState();
}

class _EditUsernameDialogState extends State<_EditUsernameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final profile = widget.userProvider.userProfile;
    _controller = TextEditingController(text: profile?.username ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.userProvider.updateUsername(_controller.text);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      final taken = e.toString().contains('23505');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = taken ? 'That username is taken' : 'Could not save: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Username'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Enter new username',
            errorText: _error,
          ),
          validator: validateUsername,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
