import SwiftUI

// Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4
struct PhoneLoginView: View {
  @ObservedObject var viewModel: PhoneLoginViewModel
  @FocusState private var focusedField: Field?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  let onSignedIn: (AuthenticationSession) -> Void

  init(
    viewModel: PhoneLoginViewModel,
    onSignedIn: @escaping (AuthenticationSession) -> Void = { _ in }
  ) {
    self.viewModel = viewModel
    self.onSignedIn = onSignedIn
  }

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      Group {
        switch viewModel.stage {
        case .welcome:
          welcomeContent
        case .modeSelection:
          modeSelectionContent
        case .credentials:
          credentialsContent
        }
      }
      .transition(.opacity)
    }
    .animation(reduceMotion ? nil : ShiguangTheme.Motion.standard, value: viewModel.stage)
  }

  private var welcomeContent: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 92)
      brand
      Spacer()

      VStack(spacing: ShiguangTheme.Spacing.md) {
        Text("把成长里的每一次闪光，轻轻收好。")
          .font(ShiguangTheme.Typography.body)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .multilineTextAlignment(.center)

        primaryButton(title: "开始使用", identifier: "login.begin") {
          viewModel.beginAuthentication()
        }
      }
      .padding(.horizontal, ShiguangTheme.Spacing.lg)
      .padding(.bottom, 56)
    }
  }

  private var modeSelectionContent: some View {
    VStack(spacing: 0) {
      authenticationBackButton

      brand
        .padding(.top, ShiguangTheme.Spacing.xl)

      VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.lg) {
        VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
          Text("选择进入方式")
            .font(.system(size: 26, weight: .semibold))
            .foregroundStyle(ShiguangTheme.Warm.ink)
          Text("已有账号可以直接登录，第一次使用请选择注册")
            .font(ShiguangTheme.Typography.callout)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }

        VStack(spacing: ShiguangTheme.Spacing.sm) {
          authenticationChoice(
            mode: .signIn,
            detail: "继续记录已有的成长时光",
            identifier: "login.choose.signIn"
          )
          authenticationChoice(
            mode: .register,
            detail: "创建账号，开始收藏成长瞬间",
            identifier: "login.choose.register"
          )
        }
      }
      .padding(.horizontal, ShiguangTheme.Spacing.lg)
      .padding(.top, 68)

      Spacer()
    }
  }

  private var credentialsContent: some View {
    ScrollView {
      VStack(spacing: 0) {
        authenticationBackButton

        brand
          .padding(.top, ShiguangTheme.Spacing.md)

        VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.lg) {
          VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
            Text(viewModel.mode == .signIn ? "欢迎回来" : "创建您的账号")
              .font(.system(size: 26, weight: .semibold))
              .foregroundStyle(ShiguangTheme.Warm.ink)
            Text("使用手机号\(viewModel.mode.rawValue)，继续记录孩子的成长")
              .font(ShiguangTheme.Typography.callout)
              .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          }

          modeSelector
          phoneField
          verificationCodeField

          if let validationMessage = viewModel.validationMessage {
            Text(validationMessage)
              .font(ShiguangTheme.Typography.caption)
              .foregroundStyle(ShiguangTheme.Warm.accentPressed)
              .frame(maxWidth: .infinity, alignment: .leading)
              .accessibilityIdentifier("login.validationMessage")
          }

          primaryButton(
            title: viewModel.mode == .signIn ? "登录" : "注册并继续",
            identifier: "login.phoneButton"
          ) {
            if viewModel.authenticate(), let session = viewModel.session {
              focusedField = nil
              onSignedIn(session)
            }
          }

          agreementControl
        }
        .padding(.horizontal, ShiguangTheme.Spacing.lg)
        .padding(.top, 52)
        .padding(.bottom, ShiguangTheme.Spacing.xxl)
      }
    }
    .scrollBounceBehavior(.basedOnSize)
  }

  private var authenticationBackButton: some View {
    HStack {
      Button {
        focusedField = nil
        viewModel.goBack()
      } label: {
        Image(systemName: "chevron.left")
          .font(.system(size: 18, weight: .semibold))
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("返回")
      .accessibilityIdentifier("login.back")

      Spacer()
    }
    .padding(.horizontal, ShiguangTheme.Spacing.sm)
    .padding(.top, ShiguangTheme.Spacing.xs)
  }

  private func authenticationChoice(
    mode: PhoneAuthenticationMode,
    detail: String,
    identifier: String
  ) -> some View {
    Button {
      viewModel.chooseMode(mode)
    } label: {
      HStack(spacing: ShiguangTheme.Spacing.md) {
        VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xxs) {
          Text(mode.rawValue)
            .font(ShiguangTheme.Typography.bodyEmphasized)
          Text(detail)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }

        Spacer()

        Image(systemName: "chevron.right")
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(ShiguangTheme.Warm.accentPressed)
      }
      .foregroundStyle(ShiguangTheme.Warm.ink)
      .padding(.horizontal, ShiguangTheme.Spacing.md)
      .frame(maxWidth: .infinity, minHeight: 72)
      .background(ShiguangTheme.Warm.canvasRaised)
      .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
      .overlay {
        RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control)
          .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
      }
      .contentShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityIdentifier(identifier)
  }

  private func primaryButton(
    title: String,
    identifier: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Text(title)
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(maxWidth: .infinity, minHeight: 54)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
        .contentShape(Capsule())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityIdentifier(identifier)
  }

  private var modeSelector: some View {
    HStack(spacing: 0) {
      ForEach(PhoneAuthenticationMode.allCases) { mode in
        Button {
          viewModel.mode = mode
        } label: {
          Text(mode.rawValue)
            .font(ShiguangTheme.Typography.bodyEmphasized)
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .frame(maxWidth: .infinity, minHeight: 42)
            .background(viewModel.mode == mode ? ShiguangTheme.Warm.paper : Color.clear)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(viewModel.mode == mode ? .isSelected : [])
        .accessibilityIdentifier("login.mode.\(mode == .signIn ? "signIn" : "register")")
      }
    }
    .padding(4)
    .background(ShiguangTheme.Warm.controlFill)
    .clipShape(Capsule())
  }

  private var phoneField: some View {
    HStack(spacing: ShiguangTheme.Spacing.sm) {
      Text("+86")
        .font(ShiguangTheme.Typography.bodyEmphasized)
        .foregroundStyle(ShiguangTheme.Warm.ink)

      Rectangle()
        .fill(ShiguangTheme.Warm.rule)
        .frame(width: 1, height: 22)

      TextField("请输入手机号", text: $viewModel.phoneNumber)
        .keyboardType(.phonePad)
        .textContentType(.telephoneNumber)
        .focused($focusedField, equals: .phone)
        .accessibilityIdentifier("login.phoneNumber")
    }
    .padding(.horizontal, ShiguangTheme.Spacing.md)
    .frame(minHeight: 54)
    .background(ShiguangTheme.Warm.paper)
    .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
    .overlay {
      RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control)
        .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
    }
  }

  private var verificationCodeField: some View {
    HStack(spacing: ShiguangTheme.Spacing.sm) {
      TextField("请输入短信验证码", text: $viewModel.verificationCode)
        .keyboardType(.numberPad)
        .textContentType(.oneTimeCode)
        .focused($focusedField, equals: .code)
        .accessibilityIdentifier("login.verificationCode")

      Button {
        if viewModel.requestVerificationCode() {
          focusedField = .code
        }
      } label: {
        Text(viewModel.hasRequestedVerificationCode ? "重新获取" : "获取验证码")
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Warm.accentPressed)
          .frame(minWidth: 84, minHeight: ShiguangTheme.Size.minimumTap)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("login.requestCode")
    }
    .padding(.leading, ShiguangTheme.Spacing.md)
    .padding(.trailing, ShiguangTheme.Spacing.xs)
    .frame(minHeight: 54)
    .background(ShiguangTheme.Warm.paper)
    .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
    .overlay {
      RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control)
        .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
    }
  }

  private var brand: some View {
    VStack(spacing: ShiguangTheme.Spacing.sm) {
      HStack(spacing: ShiguangTheme.Spacing.xs) {
        Text("拾")
          .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        Text("光星球")
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }
      .font(.system(size: 34, weight: .semibold, design: .rounded))
      .accessibilityElement(children: .combine)
      .accessibilityLabel("拾光星球")

      Rectangle()
        .fill(ShiguangTheme.Warm.rule)
        .frame(width: 180, height: 1)

      Text("轻量化记录孩子成长瞬间")
        .font(ShiguangTheme.Typography.callout)
        .tracking(2)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
    }
  }

  private var agreementControl: some View {
    Button {
      viewModel.hasAcceptedAgreement.toggle()
    } label: {
      HStack(alignment: .top, spacing: ShiguangTheme.Spacing.sm) {
        Image(systemName: viewModel.hasAcceptedAgreement ? "checkmark.circle.fill" : "circle")
          .font(.system(size: 21, weight: .medium))
          .foregroundStyle(
            viewModel.hasAcceptedAgreement
              ? ShiguangTheme.Warm.accentPressed
              : ShiguangTheme.Warm.tertiaryInk
          )

        Text("我已阅读并同意《用户协议》和《隐私政策》")
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .contentShape(Rectangle())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityAddTraits(viewModel.hasAcceptedAgreement ? .isSelected : [])
    .accessibilityLabel("同意用户协议与隐私政策")
    .accessibilityValue(viewModel.hasAcceptedAgreement ? "已同意" : "未同意")
    .accessibilityIdentifier("login.agreement")
  }

  private enum Field {
    case phone
    case code
  }
}

#Preview("Phone login") {
  PhoneLoginView(
    viewModel: PhoneLoginViewModel(
      now: { Date(timeIntervalSince1970: 1_800_000_000) },
      makeSessionID: {
        UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-000000000101")!
      }
    )
  )
}

#Preview("Phone register") {
  let viewModel = PhoneLoginViewModel(
    now: { Date(timeIntervalSince1970: 1_800_000_000) }
  )
  viewModel.beginAuthentication()
  viewModel.chooseMode(.register)
  return PhoneLoginView(viewModel: viewModel)
}
