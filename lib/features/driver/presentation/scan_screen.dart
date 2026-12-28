import 'dart:async';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/i18n/l10n.dart';
import '../../../app/theme.dart';
import '../../../shared/cards.dart';
import '../../../shared/formatters.dart';
import '../../../shared/widgets.dart';
import '../../booking/presentation/bookings_cubit.dart';
import '../../demo/demo_widgets.dart';
import '../../search/domain/trip.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/driver_trip_utils.dart';
import 'driver_trips_cubit.dart';
import 'qr_cubit.dart';
import 'widgets/scan_result_sheet.dart';

class ScanScreen extends StatefulWidget {
  final Trip? trip;

  const ScanScreen({super.key, this.trip});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  // Ticket QR is the only barcode we ever want here; narrowing the format set keeps MLKit from
  // spending each frame probing the ~12 other symbologies, which is what made holding a ticket
  // up to the camera feel like nothing was being detected.
  final _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [BarcodeFormat.qrCode],
  );
  late final QrCubit _qrCubit = QrCubit(context.read());
  bool _scanLocked = false;
  Trip? _scanContextTrip;

  @override
  void initState() {
    super.initState();
    _scanContextTrip = widget.trip;
  }

  @override
  void didUpdateWidget(covariant ScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trip != null) _scanContextTrip = widget.trip;
  }

  /// The trip shown in the banner: the one the driver opened this screen for, or -- when they
  /// just tapped the Scan tab -- our best guess at what they are boarding right now.
  Trip? _scanTrip(DriverTripsCubit cubit) =>
      _scanContextTrip ??
      resolveDriverScanContextTrip(
        null,
        activeTrip: cubit.activeTrip,
        upcoming: cubit.state.items.map((b) => b.trip).whereType<Trip>(),
      );

  /// The trip the scan is *restricted* to, which is only ever one the driver picked deliberately
  /// (the active-trip card, or a trip's own page). A guessed trip must never become the filter:
  /// scan_ticket_qr treats p_expected_trip_id as a hard reject, so passing a guess made every
  /// ticket for the driver's other assigned trips come back as "هذه التذكرة لرحلة أخرى". With no
  /// explicit choice we send null and let the function's own driver-assignment check authorize,
  /// which is the rule that actually matters.
  String? get _expectedTripId => _scanContextTrip?.id;

  @override
  void dispose() {
    unawaited(_qrCubit.close());
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  // The camera is deliberately left running while a scan is in flight: `_scanLocked` already
  // gates onDetect, and stop()/start() round-trips on mobile_scanner 5.x frequently come back
  // with a dead preview, which left the driver staring at a frozen frame that never scanned again.
  void _resumeScanner() {
    if (!mounted || !_scanLocked) return;
    setState(() => _scanLocked = false);
  }

  Future<void> _handleCode(String code, Trip? scanTrip) async {
    if (_scanLocked || code.trim().isEmpty || !mounted) return;
    setState(() => _scanLocked = true);

    final res = await _qrCubit.scan(code, expectedTripId: _expectedTripId);
    if (!mounted || res == null) {
      _resumeScanner();
      return;
    }
    _showScanResult(res, scanTrip);
  }

  void _showScanResult(ScanResult r, Trip? scanTrip) {
    if (!mounted) return;
    if (r.valid) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => ScanResultSheet(
        result: r,
        scanTrip: scanTrip,
        onManifest: scanTrip == null
            ? null
            : () {
                Navigator.pop(sheetCtx);
                context.push('/driver/trip', extra: scanTrip);
              },
        onContinue: () => Navigator.pop(sheetCtx),
      ),
    ).then((_) {
      if (!mounted) return;
      _qrCubit.clear();
      if (r.valid) context.read<DriverTripsCubit>().loadTrips();
      _resumeScanner();
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<DriverTripsCubit, BookingsState>(
        builder: (ctx, _) {
          final scanTrip = _scanTrip(ctx.read<DriverTripsCubit>());
          return Scaffold(
            appBar: AppBar(
              title: Text(context.tr('driver.scanTitle')),
              actions: [
                if (scanTrip != null)
                  TextButton(
                    onPressed: () => context.push('/driver/trip', extra: scanTrip),
                    child: Text(context.tr('driver.viewManifest')),
                  ),
              ],
            ),
            body: Column(
              children: [
                if (scanTrip != null) _ScanTripBanner(trip: scanTrip),
                DemoScanBar(onCode: (code) => _handleCode(code, scanTrip)),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      MobileScanner(
                        controller: _scannerController,
                        // A denied camera permission or a busy camera used to render as a plain
                        // black rectangle, which is indistinguishable from "the scanner just
                        // isn't picking anything up". Surface the reason instead.
                        errorBuilder: (errCtx, error, _) => _ScanCameraError(error: error),
                        onDetect: (cap) {
                          // A frame can carry several candidates (and a rawValue can be null when
                          // only raw bytes decoded), so take the first one that actually has text
                          // rather than assuming it is barcodes.first.
                          for (final barcode in cap.barcodes) {
                            final code = barcode.rawValue;
                            if (code != null && code.trim().isNotEmpty) {
                              _handleCode(code, scanTrip);
                              return;
                            }
                          }
                        },
                      ),
                      if (_scanLocked)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: .35),
                          child: const Center(child: CircularProgressIndicator()),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: TextField(
                    enabled: !_scanLocked,
                    decoration: InputDecoration(labelText: context.tr('driver.scanManualHint')),
                    onSubmitted: (v) => _handleCode(v.trim(), scanTrip),
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class _ScanCameraError extends StatelessWidget {
  final MobileScannerException error;

  const _ScanCameraError({required this.error});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    final detail = error.errorDetails?.message?.trim();

    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                denied ? Icons.no_photography_outlined : Icons.videocam_off_outlined,
                color: Colors.white70,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.t(denied ? 'driver.scanCameraDenied' : 'driver.scanCameraError'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
              if (detail != null && detail.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                l10n.t('driver.scanManualFallback'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanTripBanner extends StatelessWidget {
  final Trip trip;

  const _ScanTripBanner({required this.trip});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      child: AppCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.directions_bus, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('driver.scanningFor'),
                    style: TextStyle(
                        fontSize: 11, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .55)),
                  ),
                  Text(
                    '${trip.originName} ${l10n.t('common.routeArrow')} ${trip.destinationName}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  Text(
                    formatDateTime(trip.departure, l10n.languageCode),
                    style: TextStyle(
                        fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .6)),
                  ),
                ],
              ),
            ),
            if (trip.status == 'active') Badge(text: l10n.t('driver.activeTrip'), color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
