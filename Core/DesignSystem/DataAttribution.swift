import SwiftUI

/// Required attribution for OpenStreetMap (ODbL) and Open-Meteo (CC BY 4.0).
struct DataAttribution: View {
    var body: some View {
        Text("Trail © OpenStreetMap contributors · Elevation & weather: Open-Meteo (Copernicus DEM)")
            .font(.caption2)
            .foregroundStyle(TrekColor.textSecondary)
    }
}
