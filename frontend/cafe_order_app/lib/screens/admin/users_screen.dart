import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/user_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/user_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'admin_shell.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(userControllerProvider.notifier).loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userControllerProvider);

    ref.listen<UserState>(userControllerProvider, (_, next) {
      if (next.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error!)));
        ref.read(userControllerProvider.notifier).clearError();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Accounts'),
        actions: [buildLogoutAction(context, ref)],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showUserDialog(context, ref),
        child: const Icon(Icons.person_add),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.users.isEmpty
              ? const Center(child: Text('No staff accounts found.'))
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(userControllerProvider.notifier).loadAll(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.users.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) => _UserCard(user: state.users[i]),
                  ),
                ),
    );
  }
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});
  final UserModel user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final self = ref.watch(authControllerProvider).user;
    final isSelf = self?.id == user.id;

    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppColors.surfaceVariant,
          child: Text(
            user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
            style: AppTextStyles.titleMedium
                .copyWith(color: AppColors.primary),
          ),
        ),
        title: Text(user.fullName, style: AppTextStyles.titleMedium),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('@${user.username}', style: AppTextStyles.bodySmall),
            const SizedBox(height: 4),
            Row(
              children: [
                _RoleChip(role: user.role),
                if (!user.active) ...[
                  const SizedBox(width: 8),
                  _chip('Inactive', AppColors.error),
                ],
                if (isSelf) ...[
                  const SizedBox(width: 8),
                  _chip('You', AppColors.info),
                ],
              ],
            ),
          ],
        ),
        trailing: isSelf
            ? null
            : PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') _showUserDialog(context, ref, user: user);
                  if (v == 'password') _showPasswordDialog(context, ref, user);
                  if (v == 'delete') _confirmDelete(context, ref, user);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                      value: 'password', child: Text('Reset Password')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete',
                        style: TextStyle(color: AppColors.error)),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(color: color),
        ),
      );

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, UserModel user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete account'),
        content: Text('Delete ${user.fullName}? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true) {
      ref.read(userControllerProvider.notifier).delete(user.id);
    }
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role});
  final String role;

  @override
  Widget build(BuildContext context) {
    final color = switch (role) {
      'ADMIN' => AppColors.error,
      'CASHIER' => AppColors.info,
      'WAITER' => AppColors.info,
      'WORKER' => AppColors.warning,
      _ => AppColors.textSecondary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        role,
        style: AppTextStyles.caption.copyWith(color: color),
      ),
    );
  }
}

void _showUserDialog(BuildContext context, WidgetRef ref,
    {UserModel? user}) {
  showModalBottomSheet(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _UserForm(existing: user, ref: ref),
  );
}

class _UserForm extends StatefulWidget {
  const _UserForm({this.existing, required this.ref});
  final UserModel? existing;
  final WidgetRef ref;

  @override
  State<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends State<_UserForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _full;
  late final TextEditingController _user;
  late final TextEditingController _pass;
  late String _role;
  late bool _active;

  @override
  void initState() {
    super.initState();
    _full = TextEditingController(text: widget.existing?.fullName);
    _user = TextEditingController(text: widget.existing?.username);
    _pass = TextEditingController();
    _role = widget.existing?.role ?? 'CASHIER';
    _active = widget.existing?.active ?? true;
  }

  @override
  void dispose() {
    _full.dispose();
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(isEdit ? 'Edit Staff Account' : 'Add Staff Account',
                style: AppTextStyles.titleLarge),
            const SizedBox(height: 20),
            TextFormField(
              controller: _full,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _user,
              decoration: const InputDecoration(labelText: 'Username'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            if (!isEdit) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _pass,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Required' : null,
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _role,
              decoration: const InputDecoration(labelText: 'Role'),
              items: const [
                DropdownMenuItem(value: 'CASHIER', child: Text('Cashier')),
                DropdownMenuItem(value: 'WAITER', child: Text('Waiter')),
                DropdownMenuItem(value: 'WORKER', child: Text('Kitchen Worker')),
                DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
              ],
              onChanged: (v) => setState(() => _role = v!),
            ),
            if (isEdit) ...[
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Active'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primary,
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submit,
              child: Text(isEdit ? 'Save Changes' : 'Create Account'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    bool ok;
    if (widget.existing == null) {
      ok = await widget.ref.read(userControllerProvider.notifier).create(
            fullName: _full.text.trim(),
            username: _user.text.trim(),
            password: _pass.text,
            role: _role,
          );
    } else {
      ok = await widget.ref.read(userControllerProvider.notifier).update(
            id: widget.existing!.id,
            fullName: _full.text.trim(),
            username: _user.text.trim(),
            role: _role,
            active: _active,
          );
    }
    if (ok && mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}

void _showPasswordDialog(
    BuildContext context, WidgetRef ref, UserModel user) {
  final ctrl = TextEditingController();
  final formKey = GlobalKey<FormState>();
  showDialog(
    useRootNavigator: true,
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Reset password for ${user.fullName}'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: ctrl,
          obscureText: true,
          decoration:
              const InputDecoration(labelText: 'New password'),
          validator: (v) =>
              (v == null || v.length < 6) ? 'Min 6 characters' : null,
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(ctx, rootNavigator: true).pop(),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final ok = await ref
                .read(userControllerProvider.notifier)
                .resetPassword(user.id, ctrl.text);
            if (ok && ctx.mounted) Navigator.of(ctx, rootNavigator: true).pop();
          },
          child: const Text('Reset'),
        ),
      ],
    ),
  );
}
