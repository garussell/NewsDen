import SwiftUI

struct OnboardingView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @StateObject private var viewModel = OnboardingViewModel()
    @State private var showTitle = false
    @State private var showSubtitle = false
    @State private var showCategories = false
    @State private var showButton = false

    let onComplete: () -> Void

    var body: some View {
        ZStack {
            Color.theme.background
                .ignoresSafeArea()

            Group {
                if isRegularWidth {
                    ScrollView {
                        HStack(alignment: .center, spacing: 40) {
                            brandingSection(isLeading: true)
                                .frame(maxWidth: 360, alignment: .leading)

                            VStack(alignment: .leading, spacing: 24) {
                                interestHeading
                                categoryGrid
                                continueButton
                            }
                            .padding(32)
                            .frame(maxWidth: 560, alignment: .leading)
                            .background(Color.theme.surface, in: RoundedRectangle(cornerRadius: 28))
                        }
                        .frame(maxWidth: 1_060, alignment: .center)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 48)
                    }
                } else {
                    VStack(spacing: 0) {
                        Spacer()

                        brandingSection(isLeading: false)
                            .padding(.bottom, 40)

                        VStack(spacing: 16) {
                            interestHeading
                            categoryGrid
                        }
                        .padding(.horizontal, 24)

                        Spacer()

                        continueButton
                            .padding(.horizontal, 24)
                            .padding(.bottom, 32)
                    }
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2)) {
                showTitle = true
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.5)) {
                showSubtitle = true
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.8)) {
                showCategories = true
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(1.1)) {
                showButton = true
            }
        }
    }

    private var isRegularWidth: Bool {
        horizontalSizeClass == .regular
    }

    private func brandingSection(isLeading: Bool) -> some View {
        VStack(alignment: isLeading ? .leading : .center, spacing: 12) {
            Image(systemName: "newspaper.fill")
                .font(.system(size: 48))
                .foregroundStyle(Color.theme.accent)
                .opacity(showTitle ? 1 : 0)
                .scaleEffect(showTitle ? 1 : 0.5)

            Text("NewsDen")
                .font(.system(size: isRegularWidth ? 54 : 42, weight: .bold, design: .serif))
                .foregroundStyle(Color.theme.textPrimary)
                .opacity(showTitle ? 1 : 0)
                .offset(y: showTitle ? 0 : 20)

            Text("Set up a daily briefing around the stories you care about most.")
                .font(.system(size: isRegularWidth ? 18 : 16))
                .foregroundStyle(Color.theme.textSecondary)
                .multilineTextAlignment(isLeading ? .leading : .center)
                .padding(.horizontal, isRegularWidth ? 0 : 24)
                .opacity(showSubtitle ? 1 : 0)
                .offset(y: showSubtitle ? 0 : 10)
        }
    }

    private var interestHeading: some View {
        Text("Choose your interests")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(Color.theme.textSecondary)
            .textCase(.uppercase)
            .tracking(1.2)
    }

    private var continueButton: some View {
        Button(action: {
            viewModel.completeOnboarding()
            onComplete()
        }) {
            HStack(spacing: 8) {
                Text("Start Reading")
                    .font(.system(size: 17, weight: .semibold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(viewModel.canContinue ? Color.theme.accent : Color.theme.surfaceLight)
            )
        }
        .disabled(!viewModel.canContinue)
        .accessibilityIdentifier("onboarding_continue")
        .opacity(showButton ? 1 : 0)
        .offset(y: showButton ? 0 : 20)
    }

    private var categoryGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: isRegularWidth ? 160 : 130), spacing: 10)], spacing: 10) {
            ForEach(NewsCategory.allCases) { category in
                let isSelected = viewModel.selectedCategories.contains(category)

                Button {
                    viewModel.toggleCategory(category)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: category.sfSymbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isSelected ? .white : category.accentColor)

                        Text(category.displayName)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isSelected ? .white : Color.theme.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isSelected ? category.accentColor : Color.theme.surface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.clear : Color.theme.surfaceLight, lineWidth: 1)
                    )
                    .scaleEffect(isSelected ? 1.02 : 1.0)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("onboarding_category_\(category.rawValue)")
            }
        }
        .opacity(showCategories ? 1 : 0)
        .offset(y: showCategories ? 0 : 30)
    }
}

struct OnboardingView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            OnboardingView(onComplete: {})
                .previewDisplayName("Onboarding - iPhone")

            OnboardingView(onComplete: {})
                .previewDevice("iPad Pro (11-inch) (4th generation)")
                .previewDisplayName("Onboarding - iPad")
        }
    }
}
