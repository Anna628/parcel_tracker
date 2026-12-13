import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../models/parcel.dart';
import '../repositories/tracking_repository.dart';
import '../state/parcels_model.dart';
import '../theme/app_palette.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'add_parcel_screen.dart';

class ParcelDetailsScreen extends StatefulWidget {
  const ParcelDetailsScreen({super.key, required this.parcelId});

  final String parcelId;

  @override
  State<ParcelDetailsScreen> createState() => _ParcelDetailsScreenState();
}

class _ParcelDetailsScreenState extends State<ParcelDetailsScreen> {
  bool _deleting = false;
  bool _refreshing = false;

  /// Оновлення статусу через REST API перевізника (dio).
  Future<void> _refreshStatus(Parcel parcel) async {
    final s = S.of(context);
    setState(() => _refreshing = true);
    try {
      await context.read<ParcelsModel>().refreshStatus(parcel);
      if (mounted) showToast(context, s.statusUpdated, kind: ToastKind.success);
    } on TrackingException catch (e) {
      if (!mounted) return;
      final message = switch (e.reason) {
        TrackingReason.notFound => s.trackingNotFound,
        TrackingReason.unsupported => s.trackingUnsupported,
        TrackingReason.network => s.trackingNetwork,
      };
      showToast(context, message, kind: ToastKind.error);
    } catch (_) {
      if (mounted) showToast(context, s.saveFailed, kind: ToastKind.error);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _edit(Parcel parcel) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AddParcelScreen(parcel: parcel)),
      );

  Future<void> _copy(Parcel parcel) async {
    final s = S.of(context);
    await Clipboard.setData(ClipboardData(text: parcel.trackingNumber));
    if (mounted) showToast(context, s.copied, kind: ToastKind.success);
  }

  Future<void> _share(Parcel parcel) async {
    final s = S.of(context);
    // TODO(native): підключити share_plus і відкривати системне меню «Поділитися».
    await Clipboard.setData(ClipboardData(text: s.shareText(parcel)));
    if (mounted) showToast(context, s.shareStub);
  }

  void _showPhoto(Parcel parcel) {
    final s = S.of(context);
    final photo = parcel.photoUrl;
    if (photo == null) {
      showToast(context, s.noPhoto, kind: ToastKind.error);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                color: context.palette.avatarBackground,
                padding: photo.startsWith('http') ? EdgeInsets.zero : const EdgeInsets.all(24),
                // Фото з Firebase Storage вантажиться за посиланням; демо-фото — з асетів.
                child: photo.startsWith('http')
                    ? Image.network(
                        photo,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) => progress == null
                            ? child
                            : const Center(child: CircularProgressIndicator(color: AppPalette.green)),
                        errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined, size: 40)),
                      )
                    : Image.asset(photo, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton.filledTonal(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _delete(Parcel parcel) async {
    final s = S.of(context);
    final confirmed = await showConfirmDialog(context, question: s.deleteQuestion, actionLabel: s.delete);
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    final navigator = Navigator.of(context);
    try {
      await context.read<ParcelsModel>().delete(parcel);
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showToast(context, s.saveFailed, kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    // select: екран перебудовується лише коли змінюється саме ця посилка.
    final parcel = context.select<ParcelsModel, Parcel?>((m) => m.byId(widget.parcelId));

    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        children: [
          const DecorBox(right: -112, bottom: -105),
          const DecorBox(left: -179, top: -192, angle: -55.28, flipY: true),
          SafeArea(
            child: parcel == null
                ? const SizedBox.shrink()
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ScreenHeader(title: s.parcelDetails),
                        const SizedBox(height: 31),
                        _SummaryCard(parcel: parcel),
                        const SizedBox(height: 16),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _InfoTile(
                                  icon: Icons.calendar_month_rounded,
                                  label: s.estimatedDelivery,
                                  value: parcel.estimatedDelivery == null
                                      ? s.unknown
                                      : s.date(parcel.estimatedDelivery!),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _InfoTile(
                                  icon: Icons.location_on_rounded,
                                  label: s.fromTo,
                                  value: parcel.from == null || parcel.to == null
                                      ? s.unknown
                                      : '${parcel.from} → ${parcel.to}',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 17),
                        Text(
                          s.deliveryStatus,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text),
                        ),
                        const SizedBox(height: 14),
                        _StatusStepper(
                          current: parcel.status,
                          labels: [for (final st in ParcelStatus.values) s.status(st)],
                        ),
                        if (parcel.notes != null) ...[
                          const SizedBox(height: 20),
                          _InfoTile(icon: Icons.sticky_note_2_outlined, label: s.notesTitle, value: parcel.notes!),
                        ],
                        const SizedBox(height: 36),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _ActionTile(
                                  icon: Icons.copy_rounded,
                                  label: s.copyTracking,
                                  onTap: () => _copy(parcel),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ActionTile(
                                  icon: Icons.share_rounded,
                                  label: s.share,
                                  onTap: () => _share(parcel),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _ActionTile(
                                  icon: Icons.edit_rounded,
                                  label: s.editParcel,
                                  onTap: () => _edit(parcel),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ActionTile(
                                  icon: Icons.sync_rounded,
                                  label: s.refreshStatus,
                                  loading: _refreshing,
                                  onTap: _refreshing ? null : () => _refreshStatus(parcel),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 17),
                        OutlineActionButton(
                          label: s.checkOutPhoto,
                          icon: const Icon(Icons.crop_free_rounded),
                          height: 59,
                          onPressed: () => _showPhoto(parcel),
                        ),
                        const SizedBox(height: 12),
                        OutlineActionButton(
                          label: s.deleteParcel,
                          icon: const Icon(Icons.delete_rounded),
                          color: AppPalette.danger,
                          loading: _deleting,
                          onPressed: () => _delete(parcel),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.parcel});
  final Parcel parcel;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CarrierLogo(parcel.carrier),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parcel.title,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, height: 1.5, color: p.text),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.trackingNumberLabel}: ${parcel.trackingNumber}',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              StatusChip(s.status(parcel.status), fontSize: 11, horizontal: 16),
              const Spacer(),
              Text(s.updatedAgo(parcel.updatedAt, short: true), style: TextStyle(fontSize: 11, color: p.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.background,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppPalette.green),
              const SizedBox(width: 8),
              Flexible(child: Text(label, style: TextStyle(fontSize: 11, color: p.muted))),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.onTap, this.loading = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.background,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 73),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (loading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppPalette.green),
                  )
                else
                  Icon(icon, size: 16, color: p.text),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.5, color: p.text),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Горизонтальна шкала «Accepted → In transit → Ready for pickup → Delivered».
class _StatusStepper extends StatelessWidget {
  const _StatusStepper({required this.current, required this.labels});

  final ParcelStatus current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final currentIndex = current.index;
    final count = labels.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const edge = 12.0;
        double cx(int i) => edge + i * (w - 2 * edge) / (count - 1);
        const labelWidth = 84.0;

        return SizedBox(
          height: 46,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < count - 1; i++)
                Positioned(
                  left: cx(i),
                  width: cx(i + 1) - cx(i),
                  top: 11,
                  height: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: i < currentIndex
                          ? const LinearGradient(colors: [Color(0xFF30980E), Color(0xFF0B5607)])
                          : null,
                      color: i < currentIndex ? null : p.border,
                    ),
                  ),
                ),
              for (var i = 0; i < count; i++)
                Positioned(
                  left: cx(i) - 12,
                  top: 0,
                  width: 24,
                  height: 24,
                  child: Center(child: _node(i, currentIndex, p)),
                ),
              for (var i = 0; i < count; i++)
                Positioned(
                  left: (cx(i) - labelWidth / 2).clamp(-8.0, w - labelWidth + 8),
                  width: labelWidth,
                  top: 32,
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: i <= currentIndex ? FontWeight.w600 : FontWeight.w400,
                      color: i <= currentIndex ? p.text : p.hint,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _node(int i, int currentIndex, AppPalette p) {
    if (i == currentIndex) return const _BreathingDot();
    if (i < currentIndex) {
      return Container(
        width: 16,
        height: 16,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xFF30980E), Color(0xFF0B5607)],
          ),
        ),
      );
    }
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.background,
        border: Border.all(color: p.border, width: 2),
      ),
    );
  }
}

/// Крапка поточного статусу: світло-зелений ореол плавно «дихає».
class _BreathingDot extends StatefulWidget {
  const _BreathingDot();

  @override
  State<_BreathingDot> createState() => _BreathingDotState();
}

class _BreathingDotState extends State<_BreathingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Якщо в системі вимкнено анімації, ореол просто стоїть.
    if (MediaQuery.of(context).disableAnimations) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF28A10A);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [green, Color(0xFF095707)],
            ),
            boxShadow: [
              BoxShadow(
                color: green.withValues(alpha: 0.32 - 0.2 * t),
                spreadRadius: 2 + 6 * t,
              ),
            ],
          ),
          child: child,
        );
      },
      child: Center(
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
