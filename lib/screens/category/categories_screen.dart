
import 'package:flutter/material.dart';
import 'package:planify/core/constants/app_colors.dart';
import 'package:planify/database_helper/DatabaseHelper.dart';
import 'package:planify/models/category.dart';
import 'package:planify/screens/category/CategoryTaskScreen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Category> _categories = [];
  Map<String, int> _counts = {};
  int _allCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final categories =
    await DatabaseHelper.instance.getAllCategories();

    final allCount =
    await DatabaseHelper.instance.getTotalTaskCount();

    final counts = <String, int>{};

    for (final cat in categories) {
      counts[cat.name] =
      await DatabaseHelper.instance.getCategoryCount(cat.name);
    }

    if (!mounted) return;

    setState(() {
      _categories = categories;
      _allCount = allCount;
      _counts = counts;
      _isLoading = false;
    });
  }

  Future<void> _showAddCategoryDialog() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _AddCategoryDialog(),
    );

    if (!mounted) return;

    if (name != null && name.isNotEmpty) {
      await loadData();
    }
  }

  Future<void> _confirmDeleteCategory(Category category) async {
    if (category.isDefault) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Delete Category',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Delete "${category.name}"? Tasks already in this category '
                'will keep it, but it will no longer appear in your category list.',
            style: const TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await DatabaseHelper.instance.deleteCategory(category.name);
      await loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Categories',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: AppColors.textPrimary,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add,
              color: AppColors.primaryDark,
            ),
            tooltip: 'New category',
            onPressed: _showAddCategoryDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(18),
        itemCount: _categories.length + 1,
        itemBuilder: (context, index) {
          final bool isAllTasks = index == 0;

          final String title = isAllTasks
              ? 'All Tasks'
              : _categories[index - 1].name;

          final IconData icon = isAllTasks
              ? Icons.apps
              : _categories[index - 1].icon;

          final Color color = isAllTasks
              ? AppColors.primaryDark
              : _categories[index - 1].color;

          final int count =
          isAllTasks ? _allCount : (_counts[title] ?? 0);

          final bool isDefault = isAllTasks
              ? true
              : _categories[index - 1].isDefault;

          final Category? category =
          isAllTasks ? null : _categories[index - 1];

          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CategoryTaskScreen(
                    category: title,
                  ),
                ),
              );

              await loadData();
            },
            onLongPress: (!isDefault && category != null)
                ? () => _confirmDeleteCategory(category)
                : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.border,
                  width: 0.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    color: color,
                    size: 30,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  // Delete button for custom categories only.
                  if (!isDefault && category != null)
                    IconButton(
                      tooltip: 'Delete category',
                      onPressed: () {
                        _confirmDeleteCategory(category);
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
                        size: 22,
                      ),
                    ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      count.toString(),
                      style: const TextStyle(
                        color: AppColors.buttonText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// Separate dialog widget manages its own TextEditingController lifecycle.
class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() =>
      _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  late final TextEditingController _controller;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final trimmed = _controller.text.trim();

    if (trimmed.isEmpty || _isAdding) return;

    setState(() {
      _isAdding = true;
    });

    try {
      final exists =
      await DatabaseHelper.instance.categoryExists(trimmed);

      if (!mounted) return;

      if (exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('That category already exists'),
          ),
        );

        setState(() {
          _isAdding = false;
        });
        return;
      }

      await DatabaseHelper.instance.insertCategory(trimmed);

      if (!mounted) return;

      Navigator.of(context).pop(trimmed);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isAdding = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to add category: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: const Text(
        'New Category',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_isAdding,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'e.g. Fitness, Finance, Travel',
          hintStyle: const TextStyle(
            color: AppColors.textLight,
          ),
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.border,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.border,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 1.5,
            ),
          ),
        ),
        onSubmitted: (_) => _addCategory(),
      ),
      actions: [
        TextButton(
          onPressed: _isAdding
              ? null
              : () {
            Navigator.of(context).pop();
          },
          child: const Text(
            'Cancel',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.buttonPrimary,
            foregroundColor: AppColors.buttonText,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _isAdding ? null : _addCategory,
          child: _isAdding
              ? const SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.buttonText,
            ),
          )
              : const Text(
            'Add',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
