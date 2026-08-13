import SwiftUI

struct AppRootView: View {
  enum Phase {
    case login
    case onboarding
    case timeline
  }

  @State private var phase: Phase
  @State private var onboardingProfile: OnboardingProfile?
  @State private var personalProfile = PersonalProfile.empty
  @StateObject private var loginViewModel = PhoneLoginViewModel()
  @StateObject private var onboardingViewModel = OnboardingViewModel()
  @ObservedObject private var timelineViewModel: TimelineViewModel
  private let aiClient: AnyNoteAIClient

  init(
    timelineViewModel: TimelineViewModel,
    aiClient: AnyNoteAIClient = AnyNoteAIClient(UnavailableNoteAIClient()),
    startsInTimeline: Bool
  ) {
    self.timelineViewModel = timelineViewModel
    self.aiClient = aiClient
    _phase = State(initialValue: startsInTimeline ? .timeline : .login)
  }

  var body: some View {
    Group {
      switch phase {
      case .login:
        PhoneLoginView(viewModel: loginViewModel) { session in
          personalProfile = PersonalProfile(
            name: personalProfile.name,
            phoneNumber: session.phoneNumber,
            address: personalProfile.address,
            email: personalProfile.email,
            gender: personalProfile.gender,
            birthday: personalProfile.birthday,
            occupation: personalProfile.occupation,
            bio: personalProfile.bio,
            avatarData: personalProfile.avatarData
          )
          phase = .onboarding
        }
      case .onboarding:
        OnboardingFlowView(
          viewModel: onboardingViewModel,
          onExit: { phase = .login },
          onCompleted: { profile in
            onboardingProfile = profile
            phase = .timeline
          }
        )
      case .timeline:
        TimelineView(
          viewModel: timelineViewModel,
          aiClient: aiClient,
          birthday: onboardingProfile?.birthday,
          personalProfile: $personalProfile
        )
      }
    }
  }
}
