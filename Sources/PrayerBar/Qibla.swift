import Adhan
import SwiftUI

struct QiblaView: View {
    let model: AppModel
    @State private var spin = false

    var body: some View {
        let bearing = Qibla(coordinates: Coordinates(latitude: model.place.lat, longitude: model.place.lon)).direction
        VStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.4), lineWidth: 2)
                ForEach(0..<12, id: \.self) { i in
                    Rectangle().fill(Color.secondary)
                        .frame(width: 1.5, height: i % 3 == 0 ? 10 : 5)
                        .offset(y: -66)
                        .rotationEffect(.degrees(Double(i) * 30))
                }
                Text(L.t("N")).font(.caption.bold()).offset(y: -50)
                Image(systemName: "location.north.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Color(hex: 0xC9A227))
                    .rotationEffect(.degrees(spin ? bearing : 0))
            }
            .frame(width: 150, height: 150)
            Text(L.t("Qibla %d°", Int(bearing.rounded()))).font(.system(.title3, design: .rounded).weight(.semibold))
            Text(L.t("Clockwise from true north, as seen from %@", model.place.name))
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(width: 240)
        .onAppear { withAnimation(.spring(response: 1.4, dampingFraction: 0.55)) { spin = true } }
        .accessibilityElement(children: .combine)
    }
}
