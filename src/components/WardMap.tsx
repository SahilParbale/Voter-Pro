import { useState } from 'react';
import { MapContainer, TileLayer, LayersControl, Polygon, Tooltip, useMapEvents, Marker } from 'react-leaflet';
import 'leaflet/dist/leaflet.css';
import L from 'leaflet';

// Fix for default marker icon issues in Leaflet with Webpack/Vite
// @ts-ignore
import icon from 'leaflet/dist/images/marker-icon.png';
// @ts-ignore
import iconShadow from 'leaflet/dist/images/marker-shadow.png';

let DefaultIcon = L.icon({
    iconUrl: icon,
    shadowUrl: iconShadow,
    iconSize: [25, 41],
    iconAnchor: [12, 41],
});

L.Marker.prototype.options.icon = DefaultIcon;

interface WardMapProps {
    onBack: () => void;
}

// Helper component to handle map clicks
const MapClickLogger = ({ isTracing, onMapClick }: { isTracing: boolean; onMapClick: (latlng: L.LatLng) => void }) => {
    useMapEvents({
        click(e) {
            if (isTracing) {
                onMapClick(e.latlng);
            }
        },
    });
    return null;
};

const WardMap = ({ onBack }: WardMapProps) => {
    // Ward 27 (Navi Peth - Parvati)
    const centerPosition: [number, number] = [18.5011, 73.8428];
    const [showOfficialMap, setShowOfficialMap] = useState(false);

    // Manual Tracing State
    const [isTracing, setIsTracing] = useState(false);
    const [customBoundary, setCustomBoundary] = useState<[number, number][]>([]);

    // Official Boundary (Red) - Traced by User
    const officialBoundary: [number, number][] = [
        [18.500915479427793, 73.85857343673707],
        [18.511455786342182, 73.84511947631837],
        [18.51213742477151, 73.8438105583191],
        [18.512819060485597, 73.84384274482728],
        [18.513653297515038, 73.84302735328676],
        [18.512025514170897, 73.84136438369752],
        [18.51014337037662, 73.84001255035402],
        [18.507599899930522, 73.83735179901124],
        [18.50609414761535, 73.83654713630678],
        [18.504568033780927, 73.83655786514284],
        [18.501851517495457, 73.83684754371644],
        [18.49928757494854, 73.83618235588075],
        [18.498158207123904, 73.83549571037294],
        [18.49752738581787, 73.83632183074953],
        [18.49752738581787, 73.83838176727296],
        [18.498585536365887, 73.83867144584657],
        [18.499145132570302, 73.83905768394472],
        [18.501027397292177, 73.83916497230531],
        [18.500935828135844, 73.84222269058229],
        [18.502695982230986, 73.84374618530275],
        [18.50284859589544, 73.84523749351503],
        [18.50111896639953, 73.84564518928529],
        [18.501037571639856, 73.8476085662842],
        [18.50051867913737, 73.84913206100465],
        [18.49949106385479, 73.8505268096924],
        [18.4983922208885, 73.85017275810243],
        [18.498117509045247, 73.84966850280763],
        [18.49632678400968, 73.84929299354555],
        [18.49601137027431, 73.8490676879883],
        [18.49623521233989, 73.8480591773987],
        [18.495177047270822, 73.84736180305482],
        [18.492663879032875, 73.8480055332184],
        [18.49258248025489, 73.8498616218567],
        [18.492378983140718, 73.8577687740326]
    ];

    const handleMapClick = (latlng: L.LatLng) => {
        setCustomBoundary(prev => [...prev, [latlng.lat, latlng.lng]]);
    };

    const handleCopyCoordinates = () => {
        const json = JSON.stringify(customBoundary, null, 2);
        navigator.clipboard.writeText(json);
        alert("Coordinates copied to clipboard!");
        console.log("Custom Boundary:", json);
    };

    const redOptions = { color: 'red', fillColor: 'transparent', weight: 4 };
    const blueOptions = { color: 'blue', fillColor: 'rgba(0,0,255,0.1)', weight: 2, dashArray: '5, 5' };

    return (
        <div className="h-[calc(100vh-4rem)] w-full relative">
            <div className="absolute top-4 left-4 z-[1000] flex flex-col gap-2 pointer-events-none">
                {/* Pointer events interactions enabled on buttons */}
                <div className="pointer-events-auto flex flex-col gap-2">
                    <button
                        onClick={onBack}
                        className="bg-white p-2 rounded-lg shadow-lg hover:bg-gray-100 font-medium text-sm flex items-center gap-2 w-fit"
                    >
                        ← Back
                    </button>

                    <div className="bg-white p-4 rounded-lg shadow-lg max-w-xs">
                        <h2 className="font-bold text-lg mb-1">Ward 27 (Part 227)</h2>
                        <div className="flex flex-col gap-2 mt-2">
                            <button
                                onClick={() => setShowOfficialMap(!showOfficialMap)}
                                className="bg-gray-100 text-gray-800 px-3 py-1.5 rounded text-sm hover:bg-gray-200 transition-colors border"
                            >
                                {showOfficialMap ? 'Show Interactive Map' : 'Show Official Map Image'}
                            </button>

                            <div className="border-t pt-2 mt-1">
                                <h3 className="font-semibold text-sm mb-1">Tools</h3>
                                {!isTracing ? (
                                    <button
                                        onClick={() => setIsTracing(true)}
                                        className="bg-blue-600 text-white w-full px-3 py-1.5 rounded text-sm hover:bg-blue-700 transition-colors shadow-sm"
                                    >
                                        Start Manual Tracing
                                    </button>
                                ) : (
                                    <div className="flex flex-col gap-2">
                                        <div className="text-xs bg-yellow-50 text-yellow-800 p-2 rounded border border-yellow-200">
                                            Click on map to add points.
                                            Points: {customBoundary.length}
                                        </div>
                                        <button
                                            onClick={() => setIsTracing(false)}
                                            className="bg-green-600 text-white w-full px-3 py-1.5 rounded text-sm hover:bg-green-700 transition-colors"
                                        >
                                            Stop Tracing
                                        </button>
                                        <div className="flex gap-2">
                                            <button
                                                onClick={() => setCustomBoundary(prev => prev.slice(0, -1))}
                                                className="bg-red-100 text-red-600 flex-1 px-2 py-1 rounded text-xs hover:bg-red-200"
                                            >
                                                Undo
                                            </button>
                                            <button
                                                onClick={() => setCustomBoundary([])}
                                                className="bg-red-600 text-white flex-1 px-2 py-1 rounded text-xs hover:bg-red-700"
                                            >
                                                Clear
                                            </button>
                                        </div>
                                        <button
                                            onClick={handleCopyCoordinates}
                                            className="bg-gray-800 text-white w-full px-3 py-1.5 rounded text-sm hover:bg-gray-900 transition-colors"
                                        >
                                            Copy Coordinates
                                        </button>
                                    </div>
                                )}
                            </div>
                        </div>
                    </div>
                </div>
            </div>

            {showOfficialMap ? (
                <div className="h-full w-full bg-gray-100 flex items-center justify-center p-4 overflow-auto">
                    <img
                        src="/maps/ward-27-map.png"
                        alt="Ward 27 Official Map"
                        className="max-w-full max-h-full object-contain shadow-lg border-2 border-white"
                    />
                </div>
            ) : (
                <MapContainer
                    center={centerPosition}
                    zoom={15}
                    scrollWheelZoom={true}
                    className="h-full w-full cursor-crosshair"
                >
                    <LayersControl position="topright">
                        <LayersControl.BaseLayer name="Street View">
                            <TileLayer
                                attribution='&copy; Google Maps'
                                url="https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}"
                            />
                        </LayersControl.BaseLayer>

                        <LayersControl.BaseLayer checked name="Satellite View">
                            <TileLayer
                                attribution='&copy; Google Maps'
                                url="https://mt1.google.com/vt/lyrs=y&x={x}&y={y}&z={z}"
                            />
                        </LayersControl.BaseLayer>
                    </LayersControl>

                    <MapClickLogger isTracing={isTracing} onMapClick={handleMapClick} />

                    {/* Official Boundary (Red) */}
                    <Polygon pathOptions={redOptions} positions={officialBoundary}>
                        <Tooltip sticky direction="center" className="font-bold text-red-600 bg-white/90 border-none shadow-sm px-2 py-1 rounded">
                            Ward 27 (Official)
                        </Tooltip>
                    </Polygon>

                    {/* Custom Boundary (Blue dashed) */}
                    {customBoundary.length > 0 && (
                        <>
                            <Polygon pathOptions={blueOptions} positions={customBoundary} />
                            {customBoundary.map((pos, idx) => (
                                <Marker key={idx} position={pos} icon={DefaultIcon}>
                                    <Tooltip>Point {idx + 1}</Tooltip>
                                </Marker>
                            ))}
                        </>
                    )}

                </MapContainer>
            )}
        </div>
    );
};

export default WardMap;
