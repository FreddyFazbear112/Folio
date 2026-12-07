import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthManager
    var onContinue: () -> Void
    @State private var reveal = false

    private let ink = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let gold = Color(red: 0.88, green: 0.70, blue: 0.45)

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("LibraryRoom")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .ignoresSafeArea()

            LinearGradient(
                colors: [
                    Color.black.opacity(0.36),
                    Color(red: 0.035, green: 0.027, blue: 0.022).opacity(0.50),
                    Color.black.opacity(0.82)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [gold.opacity(0.20), .clear],
                center: .center,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 34)

                Image("FolioEmblem")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 218, height: 218)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .strokeBorder(gold.opacity(0.34), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.42), radius: 30, x: 0, y: 18)
                    .scaleEffect(reveal ? 1 : 0.97)
                    .opacity(reveal ? 1 : 0.92)
                    .accessibilityHidden(true)

                Text("Folio")
                    .font(.system(size: 58, weight: .regular, design: .serif))
                    .tracking(-1.5)
                    .foregroundStyle(ink)
                    .padding(.top, 20)

                Text("Read. Explore. Belong.")
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(gold.opacity(0.96))
                    .padding(.top, 9)

                Spacer(minLength: 48)

                VStack(spacing: 16) {
                    Button(action: onContinue) {
                        HStack {
                            Text("Get Started")
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color(red: 0.12, green: 0.075, blue: 0.04))
                        .padding(.horizontal, 22)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.94, green: 0.77, blue: 0.52), Color(red: 0.72, green: 0.49, blue: 0.27)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 15)
                        )
                        .shadow(color: gold.opacity(0.20), radius: 18, x: 0, y: 8)
                    }
                    .buttonStyle(.plain)

                    Button {
                        auth.signInWithGoogle()
                    } label: {
                        Text("Sign In")
                            .font(.system(size: 14, weight: .medium, design: .serif))
                            .foregroundStyle(ink.opacity(0.92))
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }

                Text("YOUR PERSONAL READING SPACE")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(2.0)
                    .foregroundStyle(ink.opacity(0.56))
                    .padding(.top, 24)
                    .padding(.bottom, 28)
            }
            .padding(.horizontal, 34)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                reveal = true
            }
        }
    }
}