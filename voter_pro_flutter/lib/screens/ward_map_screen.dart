import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class WardMapScreen extends StatefulWidget {
  const WardMapScreen({super.key});

  @override
  State<WardMapScreen> createState() => _WardMapScreenState();
}

class _WardMapScreenState extends State<WardMapScreen> {
  final MapController _mapController = MapController();

  final List<LatLng> _customBoundary = [];
  bool _isTracing = false;

  static final List<LatLng> _officialBoundary = [
    const LatLng(18.500915479427793, 73.85857343673707),
    const LatLng(18.511455786342182, 73.84511947631837),
    const LatLng(18.51213742477151, 73.8438105583191),
    const LatLng(18.512819060485597, 73.84384274482728),
    const LatLng(18.513653297515038, 73.84302735328676),
    const LatLng(18.512025514170897, 73.84136438369752),
    const LatLng(18.51014337037662, 73.84001255035402),
    const LatLng(18.507599899930522, 73.83735179901124),
    const LatLng(18.50609414761535, 73.83654713630678),
    const LatLng(18.504568033780927, 73.83655786514284),
    const LatLng(18.501851517495457, 73.83684754371644),
    const LatLng(18.49928757494854, 73.83618235588075),
    const LatLng(18.498158207123904, 73.83549571037294),
    const LatLng(18.49752738581787, 73.83632183074953),
    const LatLng(18.49752738581787, 73.83838176727296),
    const LatLng(18.498585536365887, 73.83867144584657),
    const LatLng(18.499145132570302, 73.83905768394472),
    const LatLng(18.501027397292177, 73.83916497230531),
    const LatLng(18.500935828135844, 73.84222269058229),
    const LatLng(18.502695982230986, 73.84374618530275),
    const LatLng(18.50284859589544, 73.84523749351503),
    const LatLng(18.50111896639953, 73.84564518928529),
    const LatLng(18.501037571639856, 73.8476085662842),
    const LatLng(18.50051867913737, 73.84913206100465),
    const LatLng(18.49949106385479, 73.8505268096924),
    const LatLng(18.4983922208885, 73.85017275810243),
    const LatLng(18.498117509045247, 73.84966850280763),
    const LatLng(18.49632678400968, 73.84929299354555),
    const LatLng(18.49601137027431, 73.8490676879883),
    const LatLng(18.49623521233989, 73.8480591773987),
    const LatLng(18.495177047270822, 73.84736180305482),
    const LatLng(18.492663879032875, 73.8480055332184),
    const LatLng(18.49258248025489, 73.8498616218567),
    const LatLng(18.492378983140718, 73.8577687740326),
  ];

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    if (_isTracing) {
      setState(() => _customBoundary.add(point));
    } else {
      final l10n = AppLocalizations.of(context)!;
      final lat = L10nFormat.digits(context, point.latitude.toStringAsFixed(4));
      final lng = L10nFormat.digits(context, point.longitude.toStringAsFixed(4));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.map_selectedCoords(lat, lng)),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: l10n.map_directions,
            onPressed: () {},
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.dashboard_map,
            subtitle: l10n.map_subtitle(L10nFormat.digits(context, '27')),
            actions: [
              AppHeaderActionButton(
                icon: Icons.my_location_rounded,
                tooltip: l10n.map_centerTooltip(L10nFormat.digits(context, '27')),
                onTap: () => _mapController.move(const LatLng(18.5011, 73.8428), 15.0),
              ),
            ],
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: const LatLng(18.5011, 73.8428),
                    initialZoom: 15.0,
                    onTap: _handleMapTap,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.voter_pro',
                    ),
                    PolygonLayer(
                      polygons: [
                        Polygon(
                          points: _officialBoundary,
                          color: AppTheme.errorColor.withValues(alpha: 0.18),
                          borderColor: AppTheme.errorColor,
                          borderStrokeWidth: 3,
                        ),
                        if (_customBoundary.length >= 3)
                          Polygon(
                            points: _customBoundary,
                            color: AppTheme.primaryColor.withValues(alpha: 0.22),
                            borderColor: AppTheme.primaryDark,
                            borderStrokeWidth: 2.5,
                          ),
                      ],
                    ),
                    MarkerLayer(
                      markers: _customBoundary
                          .map(
                            (point) => Marker(
                              point: point,
                              width: 24,
                              height: 24,
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: AppTheme.primaryDark,
                                size: 24,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),

                // Top Legend Pill
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.lightBorder),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _legendDot(
                              AppTheme.errorColor,
                              l10n.map_wardLabel(L10nFormat.digits(context, '27')),
                            ),
                            const SizedBox(width: 12),
                            _legendDot(
                              AppTheme.primaryDark,
                              l10n.map_customCount(L10nFormat.number(context, _customBoundary.length)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Floating Control Dock
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppTheme.brand50,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Icon(
                                  Icons.polyline_rounded,
                                  size: 18,
                                  color: AppTheme.primaryDark,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _isTracing
                                          ? l10n.map_tracingActive
                                          : l10n.map_boundaryTools,
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      _isTracing
                                          ? l10n.map_tapToPlace(
                                              L10nFormat.number(context, _customBoundary.length),
                                            )
                                          : l10n.map_tapInspectOrTrace,
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (!_isTracing)
                            ElevatedButton.icon(
                              onPressed: () => setState(() => _isTracing = true),
                              icon: const Icon(Icons.edit_location_alt_rounded, size: 18),
                              label: Text(l10n.map_startTracing),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.successColor,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => setState(() => _isTracing = false),
                                    icon: const Icon(Icons.check_rounded, size: 18),
                                    label: Text(l10n.common_done),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _customBoundary.isEmpty
                                      ? null
                                      : () => setState(() => _customBoundary.removeLast()),
                                  child: Text(l10n.map_undo),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.errorColor,
                                    side: BorderSide(
                                      color: AppTheme.errorColor.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  onPressed: _customBoundary.isEmpty
                                      ? null
                                      : () => setState(() => _customBoundary.clear()),
                                  child: Text(l10n.map_clear),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.inkPrimary,
          ),
        ),
      ],
    );
  }
}
