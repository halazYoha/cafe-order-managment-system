import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/category_controller.dart';
import '../../models/category_model.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'admin_shell.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(categoryControllerProvider.notifier).loadAll());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(categoryControllerProvider);

    ref.listen<CategoryState>(categoryControllerProvider, (_, next) {
      if (next.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(next.error!)));
        ref.read(categoryControllerProvider.notifier).clearError();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [buildLogoutAction(context, ref)],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCategoryDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.categories.isEmpty
              ? const Center(child: Text('No categories yet.'))
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(categoryControllerProvider.notifier).loadAll(),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) =>
                        _CategoryCard(cat: state.categories[i]),
                  ),
                ),
    );
  }
}

class _CategoryCard extends ConsumerWidget {
  const _CategoryCard({required this.cat});
  final CategoryModel cat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: AppColors.surfaceVariant,
          child: Icon(Icons.category, color: AppColors.primary),
        ),
        title: Row(
          children: [
            Text(cat.name, style: AppTextStyles.titleMedium),
            if (!cat.active) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Inactive',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.error)),
              ),
            ],
          ],
        ),
        subtitle: cat.description.isNotEmpty
            ? Text(cat.description, style: AppTextStyles.bodySmall)
            : null,
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'edit') _showCategoryDialog(context, ref, cat: cat);
            if (v == 'delete') _confirmDelete(context, ref, cat);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete', style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, CategoryModel cat) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete category'),
        content: Text(
            'Delete "${cat.name}"? This will fail if menu items use it.'),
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
      ref.read(categoryControllerProvider.notifier).delete(cat.id);
    }
  }
}

void _showCategoryDialog(BuildContext context, WidgetRef ref,
    {CategoryModel? cat}) {
  showModalBottomSheet(
    useRootNavigator: true,
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CategoryForm(existing: cat, ref: ref),
  );
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({this.existing, required this.ref});
  final CategoryModel? existing;
  final WidgetRef ref;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _desc;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name);
    _desc = TextEditingController(text: widget.existing?.description);
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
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
        left: 24, right: 24, top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(isEdit ? 'Edit Category' : 'New Category',
                style: AppTextStyles.titleLarge),
            const SizedBox(height: 20),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Category name'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              decoration:
                  const InputDecoration(labelText: 'Description (optional)'),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submit,
              child: Text(isEdit ? 'Save Changes' : 'Create Category'),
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
      ok = await widget.ref.read(categoryControllerProvider.notifier).create(
            name: _name.text.trim(),
            description: _desc.text.trim(),
          );
    } else {
      ok = await widget.ref.read(categoryControllerProvider.notifier).update(
            id: widget.existing!.id,
            name: _name.text.trim(),
            description: _desc.text.trim(),
          );
    }
    if (ok && mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}
