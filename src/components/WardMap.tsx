import { useEffect, useState } from 'react';
import { MapContainer, TileLayer, LayersControl, Polygon, Tooltip, useMap } from 'react-leaflet';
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

const WardMap = ({ onBack }: WardMapProps) => {
    // Ward 19 (Kondhwa Khurd / Kaiserbag area)
    // Approximate center based on the provided map image
    const centerPosition: [number, number] = [18.475, 73.885];

    // Ultra-High Precision Boundary Trace (Vertex-by-Vertex)
    // Capturing exact street turns for Salunke Vihar, Gangadham, and Kausar Baugh
    const wardBoundary: [number, number][] = [
        // --- West Side: Gangadham / Shatrunjay / Kondhwa Main Rd ---
        [18.4795, 73.8755], // Start near Bramha Avenue
        [18.4810, 73.8755], // Up towards Gangadham
        [18.4815, 73.8765], // Jog Right (Notch 1)
        [18.4825, 73.8765], // Up
        [18.4825, 73.8755], // Jog Left
        [18.4835, 73.8755], // Up
        [18.4845, 73.8765], // Notch 2 In
        [18.4855, 73.8780], // Notch 2 Out
        [18.4862, 73.8765], // Peak Gangadham Corner

        // --- North Side: Salunke Vihar "Zig-Zags" ---
        [18.4865, 73.8790], // Step 1 Right
        [18.4875, 73.8790], // Step 1 Up
        [18.4875, 73.8810], // Step 2 Right
        [18.4885, 73.8810], // Step 2 Up (Near Army School)
        [18.4885, 73.8830], // Step 3 Right
        [18.4895, 73.8830], // Step 3 Up
        [18.4895, 73.8860], // Step 4 Right
        [18.4905, 73.8890], // Peak North (Salunke Vihar End)
        [18.4890, 73.8910], // Down SE
        [18.4885, 73.8930], // ABC Farms Corner
        [18.4870, 73.8950], // Towards NIBM

        // --- East Side: NIBM Road Curvature ---
        [18.4850, 73.8960], // NIBM Start
        [18.4830, 73.8965],
        [18.4815, 73.8968], // NIBM Chowk
        [18.4800, 73.8970], // Cloud 9
        [18.4780, 73.8975], // NIBM Annexe
        [18.4760, 73.8980], // Clover Highlands
        [18.4740, 73.8975],
        [18.4720, 73.8965],
        [18.4700, 73.8960], // Near Royale Heritage Mall

        // --- South Side: Kausar Baugh / Nullah / Irregular ---
        [18.4680, 73.8940], // Turning West
        [18.4670, 73.8920], // Sunshree Woods
        [18.4655, 73.8895], // Dip
        [18.4650, 73.8875], // Kausar Baugh curve
        [18.4655, 73.8850], // Deepest South point
        [18.4660, 73.8830],
        [18.4665, 73.8810], // Near City Lawns
        [18.4670, 73.8795],
        [18.4680, 73.8780], // Kondhwa Budruk Boundary

        // --- Return North Up Kondhwa Main Rd ---
        [18.4700, 73.8765],
        [18.4725, 73.8755], // Police Station
        [18.4750, 73.8750], // Main Rd Straight
        [18.4770, 73.8748], // Saibaba Mandir
        [18.4785, 73.8752],
        [18.4795, 73.8755]  // Closed Loop
    ];

    const redOptions = { color: 'red', fillColor: 'transparent', weight: 4 };

    return (
        <div className="h-[calc(100vh-4rem)] w-full relative">
            <div className="absolute top-4 left-4 z-[1000] flex flex-col gap-2">
                <button
                    onClick={onBack}
                    className="bg-white p-2 rounded-lg shadow-lg hover:bg-gray-100 font-medium text-sm flex items-center gap-2"
                >
                    ← Back
                </button>
                <div className="bg-white p-4 rounded-lg shadow-lg max-w-xs">
                    <h2 className="font-bold text-lg mb-1">Ward 19: Kondhwa Khurd - Kaiserbag</h2>
                    <p className="text-sm text-gray-600 mb-2">
                        Use the layer control (top right) to switch between Street and Satellite views.
                    </p>
                    <div className="flex items-center gap-2 text-xs text-red-600 font-semibold border-t pt-2">
                        <div className="w-4 h-1 bg-red-600"></div>
                        <span>Ward Boundary (Approx)</span>
                    </div>
                </div>
            </div>

            <MapContainer
                center={centerPosition}
                zoom={14}
                scrollWheelZoom={true}
                className="h-full w-full"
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

                {/* Ward 19 Boundary */}
                <Polygon pathOptions={redOptions} positions={wardBoundary}>
                    <Tooltip permanent direction="center" className="font-bold text-lg text-red-600 bg-white/80 border-none shadow-sm px-2 py-1 rounded">
                        Ward 19
                    </Tooltip>
                </Polygon>

            </MapContainer>
        </div>
    );
};

export default WardMap;
