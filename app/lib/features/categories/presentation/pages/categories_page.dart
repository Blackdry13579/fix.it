import '../../../../core/shell/management_frame.dart';
import '../../../tickets/presentation/widgets/manager_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../tickets/presentation/bloc/tickets_bloc.dart';
import '../../domain/entities/category.dart';
import '../bloc/categories_bloc.dart';

/// Catégories de pannes proposées aux demandeurs. « Autre » ne peut pas être modifiée.
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  bool _pending = false;
  String _query = '';

  Future<void> _delete(BuildContext context, Category c) async {
    final ok = await confirmDialog(
      context,
      icon: 'trash',
      title: 'Supprimer cette catégorie ?',
      text:
          '« ${c.name} » ne sera plus proposée. Les pannes déjà signalées gardent leur historique.',
      confirmLabel: 'Supprimer',
    );
    if (ok && context.mounted) {
      _pending = true;
      context.read<CategoriesBloc>().add(CategoryDeleted(c.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tickets = context.watch<TicketsBloc>().state.items;
    return BlocListener<CategoriesBloc, CategoriesState>(
      listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
      listener: (context, s) {
        if (_pending) showToastRoot(s.notice!.text);
      },
      child: Scaffold(
        body: SafeArea(
          child: BlocBuilder<CategoriesBloc, CategoriesState>(
            builder: (context, s) {
              final categories = s.items
                  .where(
                    (c) => c.name.toLowerCase().contains(
                      _query.trim().toLowerCase(),
                    ),
                  )
                  .toList();
              return PageColumn(
                max: 1200,
                children: [
                  const ManagementTopBar(title: 'Catégories de pannes'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FxSearchField(
                          hint: 'Rechercher...',
                          compact: true,
                          onChanged: (value) => setState(() => _query = value),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Material(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showCategorySheet(context),
                          child: const SizedBox(
                            width: 43,
                            height: 43,
                            child: Icon(LucideIcons.plus, size: 21),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Catégories de pannes',
                          style: AppText.body(13, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '${categories.length} résultat${categories.length > 1 ? 's' : ''}',
                        style: AppText.body(11, color: AppColors.mute),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (s.status == LoadStatus.loading && s.items.isEmpty)
                    const SkeletonCard()
                  else if (s.status == LoadStatus.failure && s.items.isEmpty)
                    ErrorState(
                      onRetry: () => context.read<CategoriesBloc>().add(
                        const CategoriesRequested(),
                      ),
                    )
                  else if (categories.isEmpty)
                    const ManagerEmptyState()
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          for (final (i, c) in categories.indexed) ...[
                            if (i > 0)
                              const Divider(height: 1, color: AppColors.line),
                            _CategoryRow(
                              category: c,
                              count: tickets
                                  .where((t) => t.categoryId == c.id)
                                  .length,
                              onEdit: () =>
                                  _showCategorySheet(context, category: c),
                              onDelete: () => _delete(context, c),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.count,
    required this.onEdit,
    required this.onDelete,
  });

  final Category category;
  final int count;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = category;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xffFFF3CD),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: AppIcon(c.icon, size: 20, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(14.5, weight: FontWeight.w700),
                ),
                Text(
                  '$count ${plural(count, 'panne', 'pannes')}${c.isOther ? ' · saisie libre' : ''}',
                  style: AppText.body(12.5, color: AppColors.ink2),
                ),
              ],
            ),
          ),
          if (!c.isOther) ...[
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Modifier ${c.name}',
              onPressed: onEdit,
              icon: const Icon(LucideIcons.pencil, size: 17),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Supprimer ${c.name}',
              onPressed: onDelete,
              icon: const Icon(
                LucideIcons.trash2,
                size: 17,
                color: AppColors.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Future<void> _showCategorySheet(BuildContext context, {Category? category}) {
  final bloc = context.read<CategoriesBloc>();
  return showFxSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: _CategorySheet(category: category),
    ),
  );
}

class _CategorySheet extends StatefulWidget {
  const _CategorySheet({this.category});

  final Category? category;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late String _icon = widget.category?.icon ?? kCategoryIcons.first;
  bool _pending = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.category != null;
    return MultiBlocListener(
      listeners: [
        BlocListener<CategoriesBloc, CategoriesState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, s) {
            if (_pending) showToastRoot(s.notice!.text);
          },
        ),
        BlocListener<CategoriesBloc, CategoriesState>(
          listenWhen: (a, b) => a.savedSeq != b.savedSeq,
          listener: (context, s) {
            if (_pending) Navigator.of(context).pop();
          },
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetTitle(
            edit ? 'Modifier la catégorie' : 'Nouvelle catégorie',
            subtitle: 'Choisissez un nom et une icône.',
          ),
          const FieldLabel('Nom de la catégorie'),
          FxField(
            compact: true,
            hint: 'Ex. Plomberie',
            controller: _name,
            autofocus: true,
            semanticLabel: 'Nom de la catégorie',
          ),
          const FieldLabel('Icône'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final ic in kCategoryIcons)
                Semantics(
                  button: true,
                  selected: _icon == ic,
                  label: 'Icône $ic',
                  child: GestureDetector(
                    onTap: () => setState(() => _icon = ic),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _icon == ic ? AppColors.ink : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _icon == ic ? AppColors.ink : AppColors.line,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: AppIcon(
                          ic,
                          size: 22,
                          color: _icon == ic ? AppColors.brand : AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          FxButton(
            label: edit ? 'Enregistrer' : 'Ajouter la catégorie',
            expand: true,
            onPressed: () {
              _pending = true;
              context.read<CategoriesBloc>().add(
                CategorySaved(
                  id: widget.category?.id,
                  name: _name.text,
                  icon: _icon,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
