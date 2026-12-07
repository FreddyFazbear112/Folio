import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthManager
    var onContinue: () -> Void
    @State private var reveal = false

    private let ink = Color(red: 0.96, green: 0.93, blue: 0.87)
    private let gold = Color(red: 0.88, green: 0.70, blue: 0.45)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.035, green: 0.027, blue: 0.022),
                    Color(red: 0.14, green: 0.082, blue: 0.043),
                    Color(red: 0.045, green: 0.034, blue: 0.027)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [Color(red: 0.72, green: 0.42, blue: 0.18).opacity(0.30), .clear],
                center: .center,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 40)

                ZStack {
                    Circle()
                        .fill(gold.opacity(0.06))
                        .frame(width: 230, height: 230)
                        .blur(radius: 28)
                    Image(systemName: "book.pages")
                        .font(.system(size: 104, weight: .ultraLight))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(
                            LinearGradient(colors: [Color(red: 1.0, green: 0.85, blue: 0.60), gold, Color(red: 0.55, green: 0.32, blue: 0.16)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .shadow(color: gold.opacity(0.24), radius: 24, x: 0, y: 12)
                        .rotation3DEffect(.degrees(reveal ? -3 : 3), axis: (x: 0.2, y: 1, z: 0))
                }
                .frame(height: 250)

                Text("Folio")
                    .font(.system(size: 58, weight: .regular, design: .serif))
                    .tracking(-1.5)
                    .foregroundStyle(ink)
                    .padding(.top, 8)

                Text("Read. Explore. Belong.")
                    .font(.system(size: 16, weight: .regular, design: .serif))
                    .foregroundStyle(gold.opacity(0.92))
                    .padding(.top, 9)

                Spacer(minLength: 52)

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
                            LinearGradient(colors: [Color(red: 0.94, green: 0.77, blue: 0.52), Color(red: 0.72, green: 0.49, blue: 0.27)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 15)
                        )
                        .shadow(color: gold.opacity(0.16), radius: 16, x: 0, y: 8)
                    }
                    .buttonStyle(.plain)

                    Button {
                        auth.signInWithGoogle()
                    } label: {
                        Text("Sign In")
                            .font(.system(size: 14, weight: .medium, design: .serif))
                            .foregroundStyle(ink.opacity(0.86))
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }

                Text("YOUR PERSONAL READING SPACE")
                    .font(.system(size: 8, weight: .medium))
                    .tracking(2.0)
                    .foregroundStyle(ink.opacity(0.42))
                    .padding(.top, 24)
                    .padding(.bottom, 28)
            }
            .padding(.horizontal, 34)
            .opacity(reveal ? 1 : 0.92)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4.0).repeatForever(autoreverses: true)) {
                reveal = true
            }
        }
    }
}
