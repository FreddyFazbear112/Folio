import SwiftUI

/// Shared, device-fitted cinematic library backdrop used throughout Folio.
struct FolioAtmosphere: View {
    var strength: Double = 0.22

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                FolioPalette.bg
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .clipped()
                    .overlay(Color.black.opacity(1 - strength))
                    .overlay(
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.20),
                                FolioPalette.bg.opacity(0.68),
                                Color.black.opacity(0.82)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
