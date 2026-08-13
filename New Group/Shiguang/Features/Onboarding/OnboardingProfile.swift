import Foundation

enum ParentIdentity: String, CaseIterable, Equatable, Sendable {
  case mother
  case father
  case other

  var title: String {
    switch self {
    case .mother:
      "妈妈"
    case .father:
      "爸爸"
    case .other:
      "其他"
    }
  }

  var avatarAssetName: String {
    switch self {
    case .mother:
      "onboarding-mother"
    case .father:
      "onboarding-father"
    case .other:
      "onboarding-caregiver"
    }
  }
}

enum ChildSex: String, CaseIterable, Equatable, Sendable {
  case girl
  case boy

  var title: String {
    switch self {
    case .girl:
      "女孩"
    case .boy:
      "男孩"
    }
  }
}

struct OnboardingProfile: Equatable, Sendable {
  let parentIdentity: ParentIdentity
  let parentIdentityDetail: String?
  let childSex: ChildSex
  let birthday: Date
  let heightCentimeters: Double
  let weightKilograms: Double
}
