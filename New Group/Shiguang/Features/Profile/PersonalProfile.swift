import Foundation

struct PersonalProfile: Equatable, Sendable {
  enum Gender: String, CaseIterable, Identifiable, Sendable {
    case unspecified = "未设置"
    case female = "女"
    case male = "男"
    case other = "其他"

    var id: String { rawValue }
  }

  enum ValidationError: Error, Equatable {
    case emptyName
    case invalidPhoneNumber
    case invalidEmail
  }

  var name: String
  var phoneNumber: String
  var address: String
  var email: String = ""
  var gender: Gender = .unspecified
  var birthday: Date?
  var occupation: String = ""
  var bio: String = ""
  var avatarData: Data?

  static let empty = PersonalProfile(
    name: "小乐妈妈",
    phoneNumber: "",
    address: "",
    email: "",
    gender: .unspecified,
    birthday: nil,
    occupation: "",
    bio: "",
    avatarData: nil
  )

  func updating(
    name: String,
    phoneNumber: String,
    address: String,
    email: String,
    gender: Gender,
    birthday: Date?,
    occupation: String,
    bio: String,
    avatarData newAvatarData: Data? = nil
  ) throws -> PersonalProfile {
    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmedName.isEmpty else {
      throw ValidationError.emptyName
    }

    let trimmedPhone = phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedPhone: String
    if trimmedPhone.isEmpty {
      normalizedPhone = ""
    } else if let value = PhoneNumberValidator.normalizedMainlandNumber(trimmedPhone) {
      normalizedPhone = value
    } else {
      throw ValidationError.invalidPhoneNumber
    }

    let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
    if !trimmedEmail.isEmpty, !Self.isValidEmail(trimmedEmail) {
      throw ValidationError.invalidEmail
    }

    return PersonalProfile(
      name: trimmedName,
      phoneNumber: normalizedPhone,
      address: address.trimmingCharacters(in: .whitespacesAndNewlines),
      email: trimmedEmail,
      gender: gender,
      birthday: birthday,
      occupation: occupation.trimmingCharacters(in: .whitespacesAndNewlines),
      bio: bio.trimmingCharacters(in: .whitespacesAndNewlines),
      avatarData: newAvatarData ?? avatarData
    )
  }

  private static func isValidEmail(_ email: String) -> Bool {
    let parts = email.split(separator: "@", omittingEmptySubsequences: false)
    guard parts.count == 2, !parts[0].isEmpty else { return false }
    let domainParts = parts[1].split(separator: ".", omittingEmptySubsequences: false)
    return domainParts.count >= 2 && domainParts.allSatisfy { !$0.isEmpty }
  }
}
