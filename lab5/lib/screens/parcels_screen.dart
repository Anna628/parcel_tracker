import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/parcels_bloc.dart';
import '../l10n/strings.dart';
import '../models/parcel.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import 'parcel_details_screen.dart';

/// Головна вкладка: список посилок. Дані, фільтр, пошук і сортування — у ParcelsBloc.
class ParcelsScreen extends StatefulWidget {
  const ParcelsScreen({super.key});

  @override
  State<ParcelsScreen> createState() => _ParcelsScreenState();
}

class _ParcelsScreenState extends State<ParcelsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleArchive(Parcel p) {
    final s = S.of(context);
    context.read<ParcelsBloc>().add(ParcelArchiveToggled(p));
    showToast(context, p.archived ? s.unarchive : s.archive, kind: ToastKind.success);
  }

  Future<void> _pickSort(ParcelSort current) async {
    final s = S.of(context);
    final bloc = context.read<ParcelsBloc>();
    final picked = await showModalBottomSheet<ParcelSort>(
      context: context,
      backgroundColor: context.palette.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(s.sortBy, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: context.palette.text)),
            const SizedBox(height: 8),
            for (final v in ParcelSort.values)
              ListTile(
                title: Text(s.sortLabel(v), style: TextStyle(color: context.palette.text)),
                trailing: v == current ? const Icon(Icons.check_circle_rounded, color: AppPalette.green) : null,
                onTap: () => Navigator.of(context).pop(v),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) bloc.add(ParcelsSortChanged(picked));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;

    return Stack(
      children: [
        const DecorBox(left: -212, bottom: -88),
        const DecorBox(right: -129, top: -143, angle: -124.72),
        SafeArea(
          bottom: false,
          child: BlocBuilder<ParcelsBloc, ParcelsState>(
            builder: (context, state) {
              final parcels = state.visible;
              final bloc = context.read<ParcelsBloc>();
              return RefreshIndicator(
                color: AppPalette.green,
                onRefresh: () async => bloc.add(const ParcelsRefreshed()),
                // CustomScrollView: заголовок, пошук і фільтри (SliverList.list) +
                // лінивий список карток (SliverList.separated) в одному скролі.
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 60, 20, 0),
                      sliver: SliverList.list(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 5),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.myParcels,
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.78,
                                      color: p.textStrong,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(foregroundColor: p.text),
                                  onPressed: () => _pickSort(state.sort),
                                  icon: const Icon(Icons.sort_rounded, size: 18),
                                  label: Text(s.sortLabel(state.sort), style: const TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _SearchField(
                            controller: _search,
                            hint: s.searchHint,
                            onChanged: () => bloc.add(ParcelsQueryChanged(_search.text)),
                          ),
                          const SizedBox(height: 18),
                          _Filters(
                            value: state.filter,
                            labels: {
                              ParcelFilter.all: s.filterAll,
                              ParcelFilter.inTransit: s.filterInTransit,
                              ParcelFilter.delivered: s.filterDelivered,
                              ParcelFilter.archive: s.filterArchive,
                            },
                            onChanged: (f) => bloc.add(ParcelsFilterChanged(f)),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                    if (state.status == ParcelsStatus.loading && state.items.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: CircularProgressIndicator(color: AppPalette.green)),
                      )
                    else if (state.status == ParcelsStatus.failure && state.items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(
                          icon: Icons.cloud_off_rounded,
                          text: s.loadFailed,
                          action: TextButton(
                            onPressed: () => bloc.add(const ParcelsSubscriptionRequested()),
                            child: Text(s.retry),
                          ),
                        ),
                      )
                    else if (parcels.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyState(icon: Icons.inventory_2_outlined, text: s.emptyParcels),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 200),
                        sliver: SliverList.separated(
                          itemCount: parcels.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 20),
                          itemBuilder: (context, i) => ParcelCard(
                            parcel: parcels[i],
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => ParcelDetailsScreen(parcelId: parcels[i].id)),
                            ),
                            onLongPress: () => _toggleArchive(parcels[i]),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 160),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: p.hint),
            const SizedBox(height: 10),
            Text(text, style: TextStyle(color: p.muted, fontSize: 14)),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.hint, required this.onChanged});

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 6, 6, 6),
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: (_) => onChanged(),
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 13, letterSpacing: 0.84, color: p.text),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(fontSize: 12, letterSpacing: 0.84, color: p.muted),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () {
                controller.clear();
                onChanged();
              },
              icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
            ),
          GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppPalette.primaryGradient),
              child: const Icon(Icons.search_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.value, required this.labels, required this.onChanged});

  final ParcelFilter value;
  final Map<ParcelFilter, String> labels;
  final ValueChanged<ParcelFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final f in ParcelFilter.values) ...[
            GestureDetector(
              onTap: () => onChanged(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 29,
                padding: EdgeInsets.symmetric(horizontal: f == ParcelFilter.all ? 20 : 22),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: f == value ? AppPalette.primaryGradient : null,
                  border: f == value ? null : Border.all(color: AppPalette.chipBorder),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  labels[f]!,
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: f == value ? 1.2 : 0.36,
                    color: f == value ? const Color(0xFFFDFDFD) : p.text,
                  ),
                ),
              ),
            ),
            if (f != ParcelFilter.values.last) const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }
}

class ParcelCard extends StatelessWidget {
  const ParcelCard({super.key, required this.parcel, required this.onTap, this.onLongPress});

  final Parcel parcel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    return Material(
      color: p.background,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.border, width: 0.75),
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(padding: const EdgeInsets.only(top: 5), child: CarrierLogo(parcel.carrier)),
              const SizedBox(width: 21),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parcel.name.isEmpty ? s.carrier(parcel.carrier) : parcel.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.72,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.trackingNumberLabel}: ${parcel.trackingNumber}',
                      style: TextStyle(fontSize: 11, letterSpacing: 0.77, color: p.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        StatusChip(s.status(parcel.status)),
                        const Spacer(),
                        Text(
                          s.updatedAgo(parcel.updatedAt),
                          style: TextStyle(fontSize: 11, letterSpacing: 0.22, color: p.text),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
