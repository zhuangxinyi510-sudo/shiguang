import Foundation

@MainActor
final class OnboardingViewModel: ObservableObject {
  enum Step: Equatable {
    case parentIdentity
    case childDetails
    case measurements
    case completed
  }

  @Published private(set) var step: Step = .parentIdentity
  @Published var parentIdentity: ParentIdentity?
  @Published private(set) var parentIdentityDetail: String?
  @Published var childSex: ChildSex?
  @Published var birthday: Date?
  @Published var heightCentimeters: Double?
  @Published var weightKilograms: Double?
  @Published private(set) var completedProfile: OnboardingProfile?
  @Published private(set) var validationMessage: String?

  private let today: () -> Date

  init(today: @escaping () -> Date = Date.init) {
    self.today = today
  }

  var maximumBirthday: Date {
    today()
  }

  var suggestedBirthday: Date {
    Calendar(identifier: .gregorian).date(
      byAdding: .year,
      value: -3,
      to: today()
    ) ?? today()
  }

  func selectSuggestedBirthdayIfNeeded() {
    if birthday == nil {
      birthday = suggestedBirthday
    }
  }

  func selectParentIdentity(_ identity: ParentIdentity) {
    parentIdentity = identity
    if identity != .other {
      parentIdentityDetail = nil
    }
    validationMessage = nil
  }

  func setOtherParentIdentity(_ detail: String) {
    parentIdentity = .other
    let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
    parentIdentityDetail = trimmed.isEmpty ? nil : trimmed
    validationMessage = nil
  }

  @discardableResult
  func advance() -> Bool {
    switch step {
    case .parentIdentity:
      return advanceFromParentIdentity()
    case .childDetails:
      return advanceFromChildDetails()
    case .measurements:
      return completeProfile()
    case .completed:
      return false
    }
  }

  func goBack() {
    validationMessage = nil

    switch step {
    case .parentIdentity:
      return
    case .childDetails:
      step = .parentIdentity
    case .measurements:
      step = .childDetails
    case .completed:
      step = .measurements
      completedProfile = nil
    }
  }

  private func advanceFromParentIdentity() -> Bool {
    guard parentIdentity != nil else {
      validationMessage = "请选择您的身份"
      return false
    }
    if parentIdentity == .other, parentIdentityDetail == nil {
      validationMessage = "请填写您的身份"
      return false
    }

    validationMessage = nil
    step = .childDetails
    return true
  }

  private func advanceFromChildDetails() -> Bool {
    guard childSex != nil else {
      validationMessage = "请选择孩子的性别"
      return false
    }
    guard let birthday else {
      validationMessage = "请选择孩子的出生日期"
      return false
    }
    guard birthday <= today() else {
      validationMessage = "出生日期不能晚于今天"
      return false
    }

    validationMessage = nil
    heightCentimeters = heightCentimeters ?? 80
    weightKilograms = weightKilograms ?? 30
    step = .measurements
    return true
  }

  private func completeProfile() -> Bool {
    guard let heightCentimeters,
          (40...220).contains(heightCentimeters)
    else {
      validationMessage = "身高需在 40–220 厘米之间"
      return false
    }
    guard let weightKilograms,
          (2...200).contains(weightKilograms)
    else {
      validationMessage = "体重需在 2–200 千克之间"
      return false
    }
    guard let parentIdentity, let childSex, let birthday else {
      validationMessage = "资料不完整，请返回检查"
      return false
    }

    completedProfile = OnboardingProfile(
      parentIdentity: parentIdentity,
      parentIdentityDetail: parentIdentityDetail,
      childSex: childSex,
      birthday: birthday,
      heightCentimeters: heightCentimeters,
      weightKilograms: weightKilograms
    )
    validationMessage = nil
    step = .completed
    return true
  }
}
