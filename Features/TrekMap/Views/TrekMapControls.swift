import SwiftUI

/// Map controls we draw ourselves so they always stay visible:
/// a read-only compass, then buttons for 2D/3D and re-centering on the hiker.
struct TrekMapControls: View {
    let camera: TrekCameraModel
    let recenter: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            CompassDial(heading: camera.heading)

            VStack(spacing: 0) {
                Button {
                    camera.togglePitch()
                } label: {
                    Text(camera.is3D ? "2D" : "3D")
                        .font(.footnote.bold())
                        .foregroundStyle(TrekColor.accent)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(camera.is3D ? "Switch to 2D" : "Switch to 3D")

                Divider().frame(width: 28)

                Button(action: recenter) {
                    Image(systemName: "location.fill")
                        .foregroundStyle(TrekColor.accent)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Center on your position")
            }
            .background(TrekColor.card, in: .rect(cornerRadius: 12))
            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        }
    }
}
