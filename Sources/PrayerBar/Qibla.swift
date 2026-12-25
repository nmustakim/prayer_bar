import Adhan
import MapKit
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
            let here = CLLocationCoordinate2D(latitude: model.place.lat, longitude: model.place.lon)
            let kaaba = CLLocationCoordinate2D(latitude: 21.4225, longitude: 39.8262)
            Map {
                Marker(model.place.name, coordinate: here)
                Marker(L.t("Kaaba"), coordinate: kaaba)
                MapPolyline(coordinates: [here, kaaba], contourStyle: .geodesic).stroke(.orange, lineWidth: 2)
            }
            .frame(width: 300, height: 220)
            Text(Measurement(value: CLLocation(latitude: here.latitude, longitude: here.longitude)
                .distance(from: CLLocation(latitude: kaaba.latitude, longitude: kaaba.longitude)), unit: UnitLength.meters)
                .formatted(.measurement(width: .abbreviated, usage: .road).locale(L.lang.locale)))
            Text(L.t("Bearing is from true north, not magnetic. A Mac has no live compass.")).font(.caption)
            Text(L.t("Qibla %d°", Int(bearing.rounded()))).font(.system(.title3, design: .rounded).weight(.semibold))
            Text(L.t("Clockwise from true north, as seen from %@", model.place.name))
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(width: 340)
        .onAppear { withAnimation(.spring(response: 1.4, dampingFraction: 0.55)) { spin = true } }
        .accessibilityElement(children: .combine)
    }
}
