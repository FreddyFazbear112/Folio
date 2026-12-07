import SwiftUI

/// Shared cinematic library backdrop used throughout Folio.
struct FolioAtmosphere: View {
    var strength: Double = 0.22

    var body: some View {
        ZStack {
            FolioPalette.bg
            Image("LibraryRoom")
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(1 - strength))
                .overlay(
                    LinearGradient(
                        colors: [Color.black.opacity(0.22), FolioPalette.bg.opacity(0.72), Color.black.opacity(0.78)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipped()
        }
        .ignoresSafeArea()
    }
}
