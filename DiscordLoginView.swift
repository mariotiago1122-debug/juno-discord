import SwiftUI

struct DiscordLoginView: View {
    @EnvironmentObject private var auth: DiscordAuthService

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer()
                Image("JunoGhost")
                    .resizable().scaledToFit()
                    .frame(width: 112, height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                Text("JUNO GPS")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .tracking(3)
                Text("Sign in with Discord to continue.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.65))
                Button {
                    auth.signIn()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "gamecontroller.fill")
                        Text(auth.isLoading ? "Connecting…" : "Continue with Discord")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(Color(red: 0.35, green: 0.39, blue: 0.95),
                                in: RoundedRectangle(cornerRadius: 15))
                    .foregroundStyle(.white)
                }
                .disabled(auth.isLoading)
                if auth.isLoading { ProgressView().tint(.white) }
                if let error = auth.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                Text("Juno requests only your basic Discord identity. Your Discord password is entered on Discord, never in Juno.")
                    .font(.caption).foregroundStyle(.white.opacity(0.48))
                    .multilineTextAlignment(.center)
                Spacer()
                Text("By continuing, you agree to Juno GPS's terms and privacy notice.")
                    .font(.caption2).foregroundStyle(.white.opacity(0.35))
                    .multilineTextAlignment(.center)
            }
            .padding(28)
        }
    }
}
