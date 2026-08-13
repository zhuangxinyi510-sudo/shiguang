import Foundation

enum PhoneAuthenticationMode: String, CaseIterable, Identifiable, Sendable {
  case signIn = "登录"
  case register = "注册"

  var id: String { rawValue }
}

enum PhoneAuthenticationStage: Equatable, Sendable {
  case welcome
  case modeSelection
  case credentials
}

enum PhoneNumberValidator {
  static func normalizedMainlandNumber(_ input: String) -> String? {
    let digits = input.filter(\.isNumber)
    let normalized = digits.hasPrefix("86") && digits.count == 13
      ? String(digits.dropFirst(2))
      : digits
    guard normalized.count == 11,
          normalized.first == "1",
          let second = normalized.dropFirst().first,
          "3456789".contains(second)
    else {
      return nil
    }
    return normalized
  }
}

@MainActor
final class PhoneLoginViewModel: ObservableObject {
  @Published private(set) var stage: PhoneAuthenticationStage = .welcome
  @Published var mode: PhoneAuthenticationMode = .signIn
  @Published var phoneNumber = "" {
    didSet {
      guard oldValue != phoneNumber, hasRequestedVerificationCode else { return }
      hasRequestedVerificationCode = false
      verificationCode = ""
    }
  }
  @Published var verificationCode = ""
  @Published var hasAcceptedAgreement = false {
    didSet {
      if hasAcceptedAgreement {
        validationMessage = nil
      }
    }
  }
  @Published private(set) var hasRequestedVerificationCode = false
  @Published private(set) var session: AuthenticationSession?
  @Published private(set) var validationMessage: String?

  private let now: () -> Date
  private let makeSessionID: () -> UUID

  init(
    now: @escaping () -> Date = Date.init,
    makeSessionID: @escaping () -> UUID = UUID.init
  ) {
    self.now = now
    self.makeSessionID = makeSessionID
  }

  func beginAuthentication() {
    stage = .modeSelection
    validationMessage = nil
  }

  func chooseMode(_ mode: PhoneAuthenticationMode) {
    self.mode = mode
    stage = .credentials
    validationMessage = nil
  }

  func goBack() {
    switch stage {
    case .welcome:
      break
    case .modeSelection:
      stage = .welcome
    case .credentials:
      stage = .modeSelection
    }
    validationMessage = nil
  }

  @discardableResult
  func requestVerificationCode() -> Bool {
    guard let normalized = PhoneNumberValidator.normalizedMainlandNumber(phoneNumber) else {
      validationMessage = "请输入正确的 11 位手机号"
      hasRequestedVerificationCode = false
      return false
    }

    phoneNumber = normalized
    hasRequestedVerificationCode = true
    validationMessage = nil
    return true
  }

  @discardableResult
  func authenticate() -> Bool {
    guard let normalized = PhoneNumberValidator.normalizedMainlandNumber(phoneNumber) else {
      validationMessage = "请输入正确的 11 位手机号"
      return false
    }
    guard hasRequestedVerificationCode else {
      validationMessage = "请先获取短信验证码"
      return false
    }
    guard verificationCode.count == 6, verificationCode.allSatisfy(\.isNumber) else {
      validationMessage = "请输入 6 位短信验证码"
      return false
    }
    guard hasAcceptedAgreement else {
      validationMessage = "请先阅读并同意用户协议与隐私政策"
      return false
    }

    session = AuthenticationSession(
      id: makeSessionID(),
      method: .phoneNumber,
      phoneNumber: normalized,
      startedAt: now()
    )
    validationMessage = nil
    return true
  }
}
