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
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.16),
                        FolioPalette.bg.opacity(0.58),
                        FolioPalette.bg.opacity(0.82)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RadialGradient(
                    colors: [FolioPalette.gold.opacity(strength * 0.52), .clear],
                    center: .topTrailing,
                    startRadius: 8,
                    endRadius: 440
                )
                RadialGradient(
                    colors: [Color(red: 0.34, green: 0.17, blue: 0.08).opacity(0.16), .clear],
                    center: .bottomLeading,
                    startRadius: 4,
                    endRadius: 330
                )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Native Liquid Glass on iOS 26+, with a material fallback for older supported devices.
struct FolioGlassSurface: ViewModifier {
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    func folioGlassSurface(cornerRadius: CGFloat = 18) -> some View {
        modifier(FolioGlassSurface(cornerRadius: cornerRadius))
    }
}
