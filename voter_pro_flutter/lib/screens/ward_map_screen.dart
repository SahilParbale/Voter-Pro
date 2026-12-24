import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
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

  Widget _buildMapArea(BuildContext context, AppLocalizations l10n, bool isDesktop) {
    final wardStr = L10nFormat.digits(context, '27');
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: const MapOptions(
            initialCenter: LatLng(18.5011, 73.8428),
            initialZoom: 15.0,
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
              ],
            ),
          ],
        ),

        // Top Legend Pill + Recenter Button on Desktop
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.lightBorder),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: _legendDot(AppTheme.errorColor, l10n.map_wardLabel(wardStr)),
              ),
              if (isDesktop)
                ElevatedButton.icon(
                  onPressed: () => _mapController.move(const LatLng(18.5011, 73.8428), 15.0),
                  icon: const Icon(Icons.my_location_rounded, size: 17),
                  label: Text(l10n.map_centerTooltip(wardStr)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);
    final wardStr = L10nFormat.digits(context, '27');

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.lightBorder),
              borderRadius: BorderRadius.circular(18),
            ),
            child: _buildMapArea(context, l10n, true),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.dashboard_map,
            subtitle: l10n.map_subtitle(wardStr),
            actions: [
              AppHeaderActionButton(
                icon: Icons.my_location_rounded,
                tooltip: l10n.map_centerTooltip(wardStr),
                onTap: () => _mapController.move(const LatLng(18.5011, 73.8428), 15.0),
              ),
            ],
          ),
          Expanded(child: _buildMapArea(context, l10n, false)),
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
            fontWeight: FontWeight.w500,
            color: AppTheme.inkPrimary,
          ),
        ),
      ],
    );
  }
}
