import SwiftUI

struct WelcomeView: View {
    var onContinue: () -> Void
    @State private var reveal = false
    private let paper = Color(red: 0.075, green: 0.061, blue: 0.049)
    private let ink = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let walnut = Color(red: 0.48, green: 0.30, blue: 0.17)

    var body: some View {
        ZStack {
            ZStack {
                LinearGradient(colors: [Color(red: 0.15, green: 0.095, blue: 0.055), paper, Color.black], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
                RadialGradient(colors: [Color(red: 0.85, green: 0.59, blue: 0.30).opacity(0.18), .clear], center: .center, startRadius: 4, endRadius: 260).ignoresSafeArea()
            }
            VStack(spacing: 0) {
                HStack {
                    Text("FOLIO").font(.system(size: 12, weight: .bold, design: .rounded)).tracking(4).foregroundStyle(ink)
                    Spacer()
                    Text("THE ART OF SLOW READING").font(.system(size: 8, weight: .medium)).tracking(1.8).foregroundStyle(ink.opacity(0.48))
                }
                .foregroundStyle(ink)
                .padding(.top, 16)

                Spacer(minLength: 24)
                ZStack {
                    Circle().stroke(ink.opacity(0.14), lineWidth: 1).frame(width: 270, height: 270)
                    Circle().stroke(ink.opacity(0.08), lineWidth: 1).frame(width: 222, height: 222)
                    RoundedRectangle(cornerRadius: 5)
                        .fill(LinearGradient(colors: [walnut, Color(red: 0.28, green: 0.22, blue: 0.19)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 118, height: 174)
                        .overlay {
                            VStack(spacing: 10) {
                                Rectangle().fill(.white.opacity(0.45)).frame(height: 1)
                                Image(systemName: "leaf").font(.system(size: 24, weight: .ultraLight))
                                Text("FOLIO").font(.system(size: 13, weight: .medium, design: .serif)).tracking(3)
                                Spacer()
                                Rectangle().fill(.white.opacity(0.45)).frame(height: 1)
                            }
                            .foregroundStyle(Color(red: 0.98, green: 0.87, blue: 0.68))
                            .padding(12)
                        }
                        .shadow(color: .black.opacity(0.22), radius: 18, x: 8, y: 14)
                        .rotation3DEffect(.degrees(reveal ? -8 : 5), axis: (x: 0.3, y: 1, z: 0), perspective: 0.65)
                        .offset(x: reveal ? -4 : 5, y: reveal ? -3 : 5)
                    Image(systemName: "sparkle").font(.system(size: 19, weight: .light)).offset(x: 105, y: -96)
                    Image(systemName: "sparkle").font(.system(size: 11, weight: .light)).offset(x: -112, y: 79)
                }
                .foregroundStyle(walnut)
                .padding(.bottom, 36)

                Text("A LIFE BETWEEN\nTHE PAGES.")
                    .font(.system(size: 37, weight: .regular, design: .serif))
                    .tracking(-1.3)
                    .multilineTextAlignment(.center)
                    .lineSpacing(-2)
                    .foregroundStyle(ink)
                Text("Your books, your reading rituals, your own little literary corner.")
                    .font(.system(size: 14, design: .serif))
                    .lineSpacing(4)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(ink.opacity(0.72))
                    .frame(maxWidth: 290)
                    .padding(.top, 14)

                Spacer(minLength: 28)
                Button(action: onContinue) {
                    HStack {
                        Text("Enter Folio")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(red: 0.10, green: 0.075, blue: 0.05))
                    .padding(.horizontal, 21)
                    .padding(.vertical, 17)
                    .background(LinearGradient(colors: [Color(red: 0.83, green: 0.65, blue: 0.39), Color(red: 0.64, green: 0.43, blue: 0.23)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 8)
                Text("A QUIETER KIND OF SOCIAL READING")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(1.7)
                    .foregroundStyle(ink.opacity(0.5))
                    .padding(.top, 17)
                    .padding(.bottom, 22)
            }
            .padding(.horizontal, 28)
            .opacity(reveal ? 1 : 0.9)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 3.8).repeatForever(autoreverses: true)) { reveal = true }
        }
    }
}
