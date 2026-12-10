import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/icons/app_icon.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/category_art.dart';
import '../../../../core/widgets/fx_button.dart';
import '../../../../core/widgets/fx_chip.dart';
import '../../../../core/widgets/fx_field.dart';
import '../../../../core/widgets/fx_layout.dart';
import '../../../../core/widgets/fx_overlays.dart';
import '../../../../core/widgets/fx_states.dart';
import '../../../../core/widgets/shake.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart'
    show LoadStatus;
import '../../../places/domain/entities/place.dart';
import '../../../places/presentation/bloc/places_bloc.dart';
import '../../domain/entities/photo_attachment.dart';
import '../bloc/report_bloc.dart';
import '../bloc/tickets_bloc.dart';

/// Nouveau signalement en 3 étapes : lieu (avec position), description, vérification.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final _other = TextEditingController();
  final _title = TextEditingController();
  final _desc = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _back(BuildContext context) async {
    final bloc = context.read<ReportBloc>();
    if (bloc.state.step > 1) {
      bloc.add(const ReportBackPressed());
    } else {
      context.pop();
    }
  }

  Future<void> _next(BuildContext context, ReportState s) async {
    final bloc = context.read<ReportBloc>();
    if (s.step < 3) return bloc.add(const ReportNextPressed());
    final ok = await confirmDialog(
      context,
      icon: 'send',
      title: 'Envoyer le signalement ?',
      text:
          'Le responsable le recevra tout de suite${s.hasPosition ? ' avec votre position.' : '.'}',
      confirmLabel: 'Envoyer',
      cancelLabel: 'Modifier',
    );
    if (ok && context.mounted) bloc.add(const ReportSubmitted());
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<ReportBloc, ReportState>(
          listenWhen: (a, b) => a.notice != b.notice && b.notice != null,
          listener: (context, s) => showToast(
            context,
            s.notice!.text,
            isError: s.notice!.isError ? true : null,
          ),
        ),
        BlocListener<ReportBloc, ReportState>(
          listenWhen: (a, b) => a.created == null && b.created != null,
          listener: (context, s) {
            context.read<TicketsBloc>().add(const TicketsRequested());
            context.pushReplacement(
              '/report/success/${s.created!.id}?code=${s.created!.code}',
            );
          },
        ),
        BlocListener<ReportBloc, ReportState>(
          listenWhen: (a, b) =>
              a.plusOneTicketId == null && b.plusOneTicketId != null,
          listener: (context, s) {
            context.read<TicketsBloc>().add(const TicketsRequested());
            context.pushReplacement('/ticket/${s.plusOneTicketId}');
          },
        ),
      ],
      child: BlocBuilder<ReportBloc, ReportState>(
        builder: (context, s) {
          final dupOpen = s.step == 3 && s.duplicate != null;
          return PopScope(
            canPop: s.step == 1,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) {
                context.read<ReportBloc>().add(const ReportBackPressed());
              }
            },
            child: Scaffold(
              body: SafeArea(
                child: PageColumn(
                  children: [
                    FxTopBar(
                      title: 'Nouveau signalement',
                      onBack: () => _back(context),
                    ),
                    _StepsBar(step: s.step),
                    BigQuestion(
                      const [
                        '',
                        'Où est la panne ?',
                        'Description de la panne',
                        'Vérifiez et envoyez',
                      ][s.step],
                    ),
                    if (s.step == 1) _StepPlace(state: s),
                    if (s.step == 2)
                      _StepDetails(
                        state: s,
                        other: _other,
                        title: _title,
                        desc: _desc,
                      ),
                    if (s.step == 3) _StepReview(state: s),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
              bottomNavigationBar: dupOpen
                  ? null
                  : ActionBar(
                      children: [
                        FxButton(
                          label: s.step == 3
                              ? 'Valider le signalement'
                              : 'Continuer',
                          trailingIcon: s.step == 3 ? 'check' : 'arrowr',
                          expand: true,
                          loading: s.submitting,
                          onPressed: () => _next(context, s),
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

class _StepsBar extends StatelessWidget {
  const _StepsBar({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          for (var i = 1; i <= 3; i++) ...[
            if (i > 1) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 5,
                decoration: BoxDecoration(
                  color: step >= i ? AppColors.brand : AppColors.trackGrey,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ étape 1
class _StepPlace extends StatelessWidget {
  const _StepPlace({required this.state});

  final ReportState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportBloc>();
    final placesState = context.watch<PlacesBloc>().state;
    final places = placesState.items;
    Place? place;
    for (final p in places) {
      if (p.id == state.placeId) place = p;
    }
    final showManual =
        !state.hasPosition || state.manualPlace || state.placeId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SubText(
          'Utilisez votre position pour proposer un lieu ou choisissez-le à la main.',
        ),
        _GeoCard(state: state),
        if (state.hasPosition && state.autoPlace && !state.manualPlace)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.brandBorder),
            ),
            child: LayoutBuilder(
              builder: (context, c) {
                final detected = Row(
                  children: [
                    const AppIcon('pin', size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lieu le plus proche, à vérifier',
                            style: AppText.body(
                              11.5,
                              weight: FontWeight.w600,
                              color: AppColors.ink2,
                            ),
                          ),
                          Text(
                            state.placeName ?? '',
                            style: AppText.body(15, weight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
                final changeButton = TextButton(
                  onPressed: () => bloc.add(const ReportManualPlaceRequested()),
                  child: Text(
                    'Ce n’est pas ça ?',
                    style: AppText.body(13, weight: FontWeight.w700),
                  ),
                );
                if (context.isPhone || c.maxWidth < 420) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      detected,
                      Align(
                        alignment: Alignment.centerRight,
                        child: changeButton,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: detected),
                    changeButton,
                  ],
                );
              },
            ),
          ),
        if (showManual) ...[
          FieldLabel(
            state.hasPosition
                ? 'Choisir le bon lieu'
                : 'Ou choisir le lieu à la main',
          ),
          if (places.isEmpty &&
              (placesState.status == LoadStatus.initial ||
                  placesState.status == LoadStatus.loading))
            const SkeletonCard()
          else if (places.isEmpty && placesState.status == LoadStatus.failure)
            ErrorState(
              text: 'Impossible de charger les lieux.',
              onRetry: () =>
                  context.read<PlacesBloc>().add(const PlacesRequested()),
            )
          else if (places.isEmpty)
            const SubText(
              'Aucun bâtiment enregistré. Demandez au responsable du campus d’ajouter les lieux et salles.',
            )
          else
            FxChipWrap(
              chips: [
                for (final p in places)
                  FxChip(
                    label: p.name,
                    selected: state.placeId == p.id,
                    onTap: () =>
                        bloc.add(ReportPlaceSelected(id: p.id, name: p.name)),
                  ),
              ],
            ),
        ],
        if (state.fieldErrors['placeId'] case final error?)
          Text(error, style: AppText.body(12, color: AppColors.error)),
        if (place != null && place.rooms.isNotEmpty) ...[
          const FieldLabel('Salle ou endroit', hint: 'facultatif'),
          FxChipWrap(
            chips: [
              for (final r in place.rooms)
                FxChip(
                  label: r.name,
                  selected: state.room == r.name,
                  onTap: () => bloc.add(ReportRoomSelected(r.name)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _GeoCard extends StatelessWidget {
  const _GeoCard({required this.state});

  final ReportState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportBloc>();
    final done = state.geoStatus == GeoStatus.done;
    final loading = state.geoStatus == GeoStatus.loading;
    final lng = state.longitude ?? 0;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done ? AppColors.ink : AppColors.line,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, c) {
                final badge = Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: done ? AppColors.ok : AppColors.brandSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.ink,
                            ),
                          )
                        : AppIcon(
                            done ? 'check' : 'target',
                            size: 20,
                            color: done ? Colors.white : AppColors.ink,
                          ),
                  ),
                );
                final info = Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loading
                            ? 'Recherche de votre position…'
                            : (done
                                  ? 'Position récupérée'
                                  : 'Envoyer ma position'),
                        style: AppText.body(14, weight: FontWeight.w800),
                      ),
                      Text(
                        loading
                            ? 'Patientez quelques secondes.'
                            : (done
                                  ? '${(state.latitude ?? 0).abs().toStringAsFixed(4)}° ${(state.latitude ?? 0) < 0 ? 'S' : 'N'}, ${lng.abs().toStringAsFixed(4)}° ${lng < 0 ? 'O' : 'E'} · précision ±${state.accuracy} m'
                                  : 'Le technicien trouvera la panne plus vite.'),
                        style: AppText.body(12.5, color: AppColors.ink2),
                      ),
                    ],
                  ),
                );
                final refresh = FxButton(
                  label: 'Actualiser',
                  small: true,
                  style: FxButtonStyle.ghost,
                  onPressed: () => bloc.add(const ReportLocateRequested()),
                );
                if (done && (context.isPhone || c.maxWidth < 420)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [badge, const SizedBox(width: 12), info]),
                      const SizedBox(height: 8),
                      Align(alignment: Alignment.centerRight, child: refresh),
                    ],
                  );
                }
                return Row(
                  children: [
                    badge,
                    const SizedBox(width: 12),
                    info,
                    if (done) refresh,
                  ],
                );
              },
            ),
          ),

          if (!done && !loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: FxButton(
                label: 'Utiliser ma position',
                icon: 'pin',
                small: true,
                style: FxButtonStyle.dark,
                expand: true,
                onPressed: () => bloc.add(const ReportLocateRequested()),
              ),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ étape 2
class _StepDetails extends StatelessWidget {
  const _StepDetails({
    required this.state,
    required this.other,
    required this.title,
    required this.desc,
  });

  final ReportState state;
  final TextEditingController other;
  final TextEditingController title;
  final TextEditingController desc;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportBloc>();
    final categoriesState = context.watch<CategoriesBloc>().state;
    final cats = categoriesState.items;
    final shake = state.notice?.id ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        if (cats.isEmpty &&
            (categoriesState.status == LoadStatus.initial ||
                categoriesState.status == LoadStatus.loading))
          const SkeletonCard()
        else if (cats.isEmpty && categoriesState.status == LoadStatus.failure)
          ErrorState(
            text: 'Impossible de charger les catégories.',
            onRetry: () =>
                context.read<CategoriesBloc>().add(const CategoriesRequested()),
          )
        else if (cats.isEmpty)
          const SubText('Aucune catégorie enregistrée.')
        else
          LayoutBuilder(
            builder: (context, c) {
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: gridDelegate(
                  columns: c.maxWidth >= 280 && c.maxWidth < Breakpoints.tablet
                      ? 2
                      : columnsForWidth(c.maxWidth),
                  mainAxisExtent: MediaQuery.textScalerOf(
                    context,
                  ).scale(96).clamp(96, 200),
                  spacing: 10,
                ),
                itemCount: cats.length,
                itemBuilder: (_, i) {
                  final c = cats[i];
                  final on = state.categoryId == c.id;
                  return Semantics(
                    button: true,
                    selected: on,
                    label: c.name,
                    child: GestureDetector(
                      onTap: () => bloc.add(
                        ReportCategorySelected(id: c.id, isOther: c.isOther),
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: on ? AppColors.brandSoft : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: on ? AppColors.ink : AppColors.line,
                            width: 2,
                          ),
                          boxShadow: on
                              ? const [
                                  BoxShadow(
                                    color: Color(0x1F0B0B0C),
                                    blurRadius: 20,
                                    offset: Offset(0, 10),
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.ink,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: AppIcon(
                                      c.icon,
                                      size: 20,
                                      color: AppColors.brand,
                                    ),
                                  ),
                                ),
                                Text(
                                  c.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            if (on)
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    color: AppColors.brand,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Center(
                                    child: AppIcon(
                                      'check',
                                      size: 12,
                                      color: AppColors.ink,
                                      strokeWidth: 3,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        if (state.fieldErrors['categoryId'] case final error?)
          Text(error, style: AppText.body(12, color: AppColors.error)),
        if (state.categoryIsOther) ...[
          const FieldLabel('Quelle est la panne ?'),
          Shake(
            trigger: state.invalidField == 'other' ? shake : 0,
            child: FxField(
              hint: 'Ex. Ventilateur bruyant',
              controller: other,
              semanticLabel: 'Type de panne',
              errorText:
                  state.fieldErrors['otherCategory'] ??
                  (state.invalidField == 'other'
                      ? 'Indiquez quelle est la panne.'
                      : null),
              onChanged: (v) => bloc.add(ReportOtherChanged(v)),
            ),
          ),
        ],
        const FieldLabel('Titre court'),
        Shake(
          trigger: state.invalidField == 'title' ? shake : 0,
          child: FxField(
            hint: 'Ex. Lampe grillée',
            controller: title,
            semanticLabel: 'Titre',
            errorText:
                state.fieldErrors['title'] ??
                (state.invalidField == 'title'
                    ? 'Ajoutez un titre court.'
                    : null),
            onChanged: (v) => bloc.add(ReportTitleChanged(v)),
          ),
        ),
        const FieldLabel('Explication'),
        FxField(
          hint: 'Depuis quand ? Est-ce dangereux ?',
          controller: desc,
          maxLines: 3,
          semanticLabel: 'Explication',
          errorText: state.fieldErrors['description'],
          onChanged: (v) => bloc.add(ReportDescriptionChanged(v)),
        ),
        const FieldLabel('Photo de la panne', hint: '1 à 3 photos'),
        _ReportPhotos(state: state),
      ],
    );
  }
}

class _ReportPhotos extends StatelessWidget {
  const _ReportPhotos({required this.state});

  final ReportState state;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final bloc = context.read<ReportBloc>();
    try {
      final file = await ImagePicker().pickImage(source: source);
      if (file == null || !context.mounted) return;
      final name = file.name.toLowerCase();
      final mime =
          file.mimeType ??
          (name.endsWith('.png')
              ? 'image/png'
              : name.endsWith('.webp')
              ? 'image/webp'
              : name.endsWith('.jpg') || name.endsWith('.jpeg')
              ? 'image/jpeg'
              : '');
      if (!['image/jpeg', 'image/png', 'image/webp'].contains(mime)) {
        showToast(
          context,
          'Choisissez une image JPEG, PNG ou WebP.',
          isError: true,
        );
        return;
      }
      if (await file.length() > 5 * 1024 * 1024) {
        if (context.mounted) {
          showToast(
            context,
            'La photo ne doit pas dépasser 5 Mo.',
            isError: true,
          );
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (!context.mounted) return;
      bloc.add(
        ReportPhotoPicked(
          PhotoAttachment(bytes: bytes, name: file.name, mime: mime),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        showToast(
          context,
          'Impossible de sélectionner la photo. Réessayez.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.photos.isNotEmpty)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < state.photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        state.photos[i].bytes,
                        width: 88,
                        height: 88,
                        fit: BoxFit.cover,
                      ),
                    ),
                    if (state.photos[i].uploading)
                      const Positioned.fill(
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: IconButton.filled(
                        tooltip: 'Retirer la photo',
                        onPressed: () => context.read<ReportBloc>().add(
                          ReportPhotoRemoved(i),
                        ),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        if (state.photos.length < 3)
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pick(context, ImageSource.gallery),
                icon: const Icon(Icons.photo_outlined),
                label: const Text('Choisir une photo'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pick(context, ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Prendre une photo'),
              ),
            ],
          ),
        if (state.fieldErrors['photo'] ?? state.fieldErrors['photos']
            case final String error)
          Text(error, style: AppText.body(12, color: AppColors.error))
        else if (state.invalidField == 'photo')
          Text(
            'Ajoutez une photo de la panne.',
            style: AppText.body(12, color: AppColors.error),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------------ étape 3
class _StepReview extends StatelessWidget {
  const _StepReview({required this.state});

  final ReportState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ReportBloc>();
    final cats = context.watch<CategoriesBloc>().state.items;
    Category? chosen;
    for (final c in cats) {
      if (c.id == state.categoryId) chosen = c;
    }
    final catLabel =
        state.categoryIsOther && state.otherCategory.trim().isNotEmpty
        ? 'Autre : ${state.otherCategory.trim()}'
        : (chosen?.name ?? '');
    final dup = state.duplicate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              CategoryArt(chosen?.art ?? 'generic', width: 76, height: 84),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      catLabel,
                      style: AppText.body(
                        11.5,
                        weight: FontWeight.w700,
                        color: AppColors.mute,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const AppIcon('pin', size: 13, color: AppColors.ink2),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${state.placeName ?? ''}${state.room != null ? ' · ${state.room}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body(12.5, color: AppColors.ink2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 10,
                      children: [
                        if (state.hasPosition)
                          const _Attached('target', 'Position jointe'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (dup != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF6E5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFD98A)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppIcon('alert', size: 18, color: Color(0xFF9A5B00)),
                    const SizedBox(width: 8),
                    Text(
                      'Un signalement semblable existe',
                      style: AppText.body(
                        13.5,
                        weight: FontWeight.w800,
                        color: const Color(0xFF9A5B00),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: AppText.body(13.5),
                    children: [
                      TextSpan(
                        text: dup.code,
                        style: AppText.body(13.5, weight: FontWeight.w800),
                      ),
                      TextSpan(
                        text:
                            ' · ${dup.title} (${dup.placeName}, ${dup.roomLabel}). C’est peut-être la même panne.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FxButton(
                      label: 'C’est le même problème',
                      small: true,
                      style: FxButtonStyle.dark,
                      onPressed: () => bloc.add(ReportPlusOnePressed(dup.id)),
                    ),
                    FxButton(
                      label: 'Non, c’est différent',
                      small: true,
                      style: FxButtonStyle.ghost,
                      onPressed: () => bloc.add(const ReportDuplicateIgnored()),
                    ),
                  ],
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text(
            state.description.trim().isEmpty
                ? 'Pas d’explication ajoutée.'
                : state.description.trim(),
            style: AppText.body(14, color: AppColors.ink2),
          ),
        ),
      ],
    );
  }
}

class _Attached extends StatelessWidget {
  const _Attached(this.icon, this.label);

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon, size: 13),
      const SizedBox(width: 4),
      Text(label, style: AppText.body(11.5, weight: FontWeight.w700)),
    ],
  );
}
