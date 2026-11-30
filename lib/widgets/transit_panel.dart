import 'dart:async';

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_exception.dart';
import '../data/transit_repository.dart';
import '../models/transit.dart';
import '../theme/brand_colors.dart';
import '../theme/tokens.dart';
import '../utils/format.dart';
import 'common.dart';
import '../l10n/lang.dart';

/// 附近站点与实时到站。每 30 秒自动刷新（与后端缓存时长一致）。
class TransitPanel extends StatefulWidget {
  const TransitPanel({
    super.key,
    required this.repository,
    required this.at,
    required this.subtitle,
  });

  final TransitRepository repository;
  final LatLng at;
  final String subtitle;

  @override
  State<TransitPanel> createState() => _TransitPanelState();
}

class _TransitPanelState extends State<TransitPanel> {
  late Future<List<TransitStop>> _future = widget.repository.nearby(widget.at);
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _refresh() {
    setState(() => _future = widget.repository.nearby(widget.at));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.xxl,
            Space.lg,
            Space.md,
            Space.sm,
          ),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 40,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: brand.transitContainer,
                    borderRadius: BorderRadius.circular(Radii.md),
                  ),
                  child: Icon(
                    Icons.directions_transit,
                    color: brand.onTransitContainer,
                  ),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('附近公交到站', 'Nearby departures'), style: theme.textTheme.titleLarge),
                    Text(widget.subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr('刷新', 'Refresh'),
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Flexible(
          child: FutureBuilder<List<TransitStop>>(
            future: _future,
            builder: (context, snapshot) {
              final stops = snapshot.data;
              if (stops == null) {
                if (snapshot.hasError) return _error(snapshot.error);
                return const Padding(
                  padding: EdgeInsets.all(Space.xxxl),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (stops.isEmpty) {
                return EmptyState(
                  icon: Icons.wrong_location_outlined,
                  title: tr('附近 600 米内没有站点', 'No stops within 600 m'),
                );
              }
              return ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(
                  Space.lg,
                  Space.sm,
                  Space.lg,
                  Space.lg,
                ),
                itemCount: stops.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: Space.md),
                itemBuilder: (context, index) {
                  if (index == stops.length) {
                    return Text(
                      tr('数据来源：PTV Timetable API（CC BY 4.0），非 PTV 官方应用', 'Source: PTV Timetable API (CC BY 4.0). Not an official PTV app'),
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    );
                  }
                  return _StopCard(stop: stops[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _error(Object? error) {
    if (error is TransitUnavailableException) {
      return EmptyState(
        icon: Icons.cable_outlined,
        title: tr('公交数据还没接上', 'Live transit not connected yet'),
        message: error.message,
      );
    }
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: tr('暂时获取不到到站信息', 'Departures are unavailable right now'),
      message: error is AppException ? error.message : null,
      actionLabel: tr('重试', 'Retry'),
      onAction: _refresh,
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({required this.stop});

  final TransitStop stop;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = context.brand;
    final now = DateTime.now();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(stop.mode.icon, size: 20, color: brand.transit),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    stop.name,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${stop.mode.label} · ${formatDistance(stop.distanceMeters)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            if (stop.departures.isEmpty)
              Text(tr('接下来暂时没有班次', 'No upcoming services'), style: theme.textTheme.bodySmall)
            else
              for (final departure in stop.departures)
                _DepartureRow(departure: departure, now: now),
          ],
        ),
      ),
    );
  }
}

class _DepartureRow extends StatelessWidget {
  const _DepartureRow({required this.departure, required this.now});

  final TransitDeparture departure;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = context.brand;
    final minutes = departure.minutesFrom(now);
    final timeLabel = minutes == 0 ? tr('即将到站', 'Now') : tr('$minutes 分钟', '$minutes min');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: brand.transitContainer,
                borderRadius: BorderRadius.circular(Radii.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.sm,
                  vertical: Space.xxs,
                ),
                child: Text(
                  departure.route,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: brand.onTransitContainer,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              tr('往 ${departure.direction}', 'To ${departure.direction}'),
              style: theme.textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (departure.isRealtime) ...[
            Icon(Icons.sensors, size: 14, color: brand.transit),
            const SizedBox(width: Space.xs),
          ],
          Text(
            timeLabel,
            style: theme.textTheme.labelLarge?.copyWith(
              color: minutes <= 2 ? brand.transit : null,
            ),
          ),
        ],
      ),
    );
  }
}
