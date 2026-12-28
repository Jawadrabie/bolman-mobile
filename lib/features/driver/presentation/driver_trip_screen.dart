import 'dart:async';

import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/i18n/l10n.dart';
import '../../../shared/formatters.dart';
import '../../../shared/state_box.dart';
import '../../../shared/widgets.dart';
import '../../search/domain/trip.dart';
import '../../search/domain/trip_repository.dart';
import '../domain/driver_manifest_row.dart';
import '../domain/driver_repository.dart';
import 'driver_trips_cubit.dart';
import 'widgets/driver_route_card.dart';
import 'widgets/manifest_passenger_card.dart';
import 'widgets/manifest_trip_header.dart';

List<DriverManifestRow> sortManifestByRecentScan(List<DriverManifestRow> rows) {
  final sorted = [...rows];
  sorted.sort((a, b) {
    final aAt = a.boardedAt;
    final bAt = b.boardedAt;
    if (aAt != null && bAt != null) return bAt.compareTo(aAt);
    if (aAt != null) return -1;
    if (bAt != null) return 1;
    final aSeat = a.seatNumber ?? 9999;
    final bSeat = b.seatNumber ?? 9999;
    final seatCmp = aSeat.compareTo(bSeat);
    if (seatCmp != 0) return seatCmp;
    return a.passengerName.compareTo(b.passengerName);
  });
  return sorted;
}

bool _manifestMatchesSearch(DriverManifestRow row, String query) {
  final haystack = [
    row.passengerName,
    row.nationalId,
    row.passengerPhone,
    if (row.seatNumber != null) '${row.seatNumber}',
  ].join(' ').toLowerCase();
  return haystack.contains(query);
}

class DriverTripDetailsScreen extends StatefulWidget {
  final Trip trip;
  const DriverTripDetailsScreen({super.key, required this.trip});

  @override
  State<DriverTripDetailsScreen> createState() => _DriverTripDetailsScreenState();
}

class _DriverTripDetailsScreenState extends State<DriverTripDetailsScreen> {
  late final DriverRepository repo = context.read();
  late final TripRepository tripsRepo = context.read();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool completing = false;
  bool loading = true;
  bool _searchOpen = false;
  String? error;
  String _searchQuery = '';
  List<DriverManifestRow> manifest = [];
  List<TripStop> stops = [];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final next = _searchController.text.trim().toLowerCase();
      if (next == _searchQuery) return;
      setState(() => _searchQuery = next);
    });
    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus || !_searchOpen) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchOpen && !_searchFocusNode.hasFocus) {
          _closeSearch();
        }
      });
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _closeSearch() {
    if (!_searchOpen) return;
    _searchFocusNode.unfocus();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _searchOpen = false;
    });
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final results = await Future.wait([
        repo.manifest(widget.trip.id),
        tripsRepo.stops(widget.trip.id),
      ]);
      if (!mounted) return;
      setState(() {
        manifest = sortManifestByRecentScan(results[0] as List<DriverManifestRow>);
        stops = results[1] as List<TripStop>;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = mapError(e, L10n.of(context));
        loading = false;
      });
    }
  }

  int get _boardedCount =>
      manifest.where((r) => r.ticketStatus == 'boarded' || r.ticketStatus == 'completed').length;

  List<DriverManifestRow> get _visibleManifest {
    if (_searchQuery.isEmpty) return manifest;
    return manifest.where((r) => _manifestMatchesSearch(r, _searchQuery)).toList();
  }

  Future<void> _openScan() async {
    await context.push('/driver/scan', extra: widget.trip);
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final canComplete = widget.trip.status == 'active' || widget.trip.status == 'scheduled';
    final visible = _visibleManifest;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('driver.manifest')),
        leading: const BackButton(),
        actions: [
          if (manifest.isNotEmpty)
            IconButton(
              onPressed: () {
                if (_searchOpen) {
                  _closeSearch();
                } else {
                  setState(() => _searchOpen = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _searchFocusNode.requestFocus();
                  });
                }
              },
              icon: Icon(_searchOpen ? Icons.close : Icons.search),
              tooltip: context.tr('common.search'),
            ),
        ],
        bottom: _searchOpen && manifest.isNotEmpty
            ? PreferredSize(
                preferredSize: const Size.fromHeight(58),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      hintText: context.tr('driver.manifestSearch'),
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close, size: 18),
                            ),
                    ),
                  ),
                ),
              )
            : null,
      ),
      body: GestureDetector(
        onTap: _searchOpen ? _closeSearch : null,
        behavior: HitTestBehavior.translucent,
        child: RefreshIndicator(
          onRefresh: _load,
          child: Builder(
            builder: (scaffoldCtx) => StateBox(
              loading: loading,
              error: error,
              onRetry: _load,
              empty: !loading && manifest.isEmpty,
              child: ListView(
                padding: const EdgeInsets.all(18),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  ManifestTripHeader(
                    trip: widget.trip,
                    boardedCount: _boardedCount,
                    totalPassengers: manifest.length,
                    canComplete: canComplete,
                    completing: completing,
                    onScan: _openScan,
                    onComplete: completing
                        ? null
                        : () async {
                            final router = GoRouter.of(context);
                            final tripsCubit = scaffoldCtx.read<DriverTripsCubit>();
                            setState(() => completing = true);
                            try {
                              await repo.completeTrip(widget.trip.id);
                              if (!scaffoldCtx.mounted) return;
                              showAppSnack(scaffoldCtx, l10n.t('driver.completeSuccess'),
                                  type: AppSnackType.success);
                              await tripsCubit.loadTrips();
                              router.pop();
                            } catch (e) {
                              if (!scaffoldCtx.mounted) return;
                              showAppSnack(scaffoldCtx, mapError(e, l10n), type: AppSnackType.error);
                            } finally {
                              if (mounted) setState(() => completing = false);
                            }
                          },
                  ),
                  if (stops.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DriverRouteCard(stops: stops),
                  ],
                  const SizedBox(height: 8),
                  if (manifest.isNotEmpty && visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        context.tr('driver.manifestNoResults'),
                        textAlign: TextAlign.center,
                        style:
                            TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .55)),
                      ),
                    ),
                  ...visible.map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ManifestPassengerCard(row: row),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
