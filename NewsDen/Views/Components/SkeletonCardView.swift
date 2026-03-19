import SwiftUI

struct SkeletonCardView: View {
    @State private var shimmer = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.theme.surfaceLight)
                .frame(height: 180)

            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.theme.surfaceLight)
                    .frame(width: 60, height: 12)

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.theme.surfaceLight)
                    .frame(width: 40, height: 12)
            }

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.theme.surfaceLight)
                .frame(height: 18)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.theme.surfaceLight)
                .frame(width: 200, height: 18)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.theme.surfaceLight)
                .frame(height: 14)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.theme.surfaceLight)
                .frame(width: 250, height: 14)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .fill(
                    LinearGradient(
                        colors: [.clear, Color.white.opacity(0.05), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .offset(x: shimmer ? 400 : -400)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .onAppear {
            withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                shimmer = true
            }
        }
    }
}
