import SwiftUI

// Hallmark · pre-emit critique: P5 H5 E4 S5 R5 V4
struct OnboardingFlowView: View {
  @ObservedObject var viewModel: OnboardingViewModel
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isOtherIdentityPromptPresented = false
  @State private var otherIdentityDraft = ""

  let onExit: () -> Void
  let onCompleted: (OnboardingProfile) -> Void

  init(
    viewModel: OnboardingViewModel,
    onExit: @escaping () -> Void = {},
    onCompleted: @escaping (OnboardingProfile) -> Void = { _ in }
  ) {
    self.viewModel = viewModel
    self.onExit = onExit
    self.onCompleted = onCompleted
  }

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()

      VStack(spacing: 0) {
        topBar

        Group {
          switch viewModel.step {
          case .parentIdentity:
            parentIdentityStep
          case .childDetails:
            childDetailsStep
          case .measurements:
            measurementsStep
          case .completed:
            completedStep
          }
        }
        .transition(.opacity)
      }

      if isOtherIdentityPromptPresented {
        Color.black.opacity(0.18)
          .ignoresSafeArea()
          .onTapGesture(perform: cancelOtherIdentityPrompt)

        otherIdentityPrompt
          .padding(.horizontal, ShiguangTheme.Spacing.lg)
          .transition(.opacity)
      }
    }
    .animation(
      reduceMotion ? nil : ShiguangTheme.Motion.standard,
      value: viewModel.step
    )
  }

  private var otherIdentityPrompt: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.md) {
      Text("您的身份")
        .font(ShiguangTheme.Typography.sectionTitle)
        .foregroundStyle(ShiguangTheme.Warm.ink)
      Text("请填写您与孩子的关系")
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      TextField("例如：奶奶、爷爷或监护人", text: $otherIdentityDraft)
        .padding(.horizontal, ShiguangTheme.Spacing.md)
        .frame(minHeight: 50)
        .background(ShiguangTheme.Warm.canvasRaised)
        .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
        .overlay {
          RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small)
            .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
        }
        .accessibilityIdentifier("onboarding.parent.otherDetail")

      HStack(spacing: ShiguangTheme.Spacing.sm) {
        Button(action: cancelOtherIdentityPrompt) {
          Text("取消")
            .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
            .background(ShiguangTheme.Warm.controlFill)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
          .buttonStyle(.plain)
          .accessibilityIdentifier("onboarding.parent.otherCancel")

        Button {
          let trimmed = otherIdentityDraft.trimmingCharacters(in: .whitespacesAndNewlines)
          guard !trimmed.isEmpty else { return }
          viewModel.setOtherParentIdentity(trimmed)
          isOtherIdentityPromptPresented = false
        } label: {
          Text("确定")
            .frame(maxWidth: .infinity, minHeight: ShiguangTheme.Size.minimumTap)
            .background(ShiguangTheme.Warm.accent)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("onboarding.parent.otherConfirm")
      }
      .font(ShiguangTheme.Typography.bodyEmphasized)
      .foregroundStyle(ShiguangTheme.Warm.ink)
    }
    .padding(ShiguangTheme.Spacing.lg)
    .background(.ultraThinMaterial)
    .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card))
    .overlay {
      RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card)
        .stroke(Color.white.opacity(0.72), lineWidth: 1)
    }
    .shadow(color: ShiguangTheme.Warm.shadow, radius: 24, y: 10)
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("onboarding.parent.otherPrompt")
  }

  private func cancelOtherIdentityPrompt() {
    if viewModel.parentIdentityDetail == nil {
      viewModel.parentIdentity = nil
    }
    isOtherIdentityPromptPresented = false
  }

  private var topBar: some View {
    ShiguangTopBar(title: "完善资料") {
      Button {
        if viewModel.step == .parentIdentity {
          onExit()
        } else {
          viewModel.goBack()
        }
      } label: {
        Image(systemName: "chevron.left")
          .font(.system(size: 18, weight: .semibold))
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(
            width: ShiguangTheme.Size.minimumTap,
            height: ShiguangTheme.Size.minimumTap
          )
      }
      .accessibilityLabel(viewModel.step == .parentIdentity ? "返回登录" : "上一步")
      .accessibilityIdentifier("onboarding.back")
    } trailing: {
      Text(progressText)
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(minWidth: ShiguangTheme.Size.minimumTap)
        .accessibilityLabel("资料进度 \(progressText)")
    }
  }

  private var parentIdentityStep: some View {
    stepContainer(
      title: "您的身份是",
      actionTitle: "下一步",
      action: advance
    ) {
      VStack(spacing: ShiguangTheme.Spacing.md) {
        ForEach(ParentIdentity.allCases, id: \.self) { identity in
          selectionCard(
            title: identity.title,
            imageName: identity.avatarAssetName,
            isSelected: viewModel.parentIdentity == identity
          ) {
            if identity == .other {
              otherIdentityDraft = viewModel.parentIdentityDetail ?? ""
              viewModel.selectParentIdentity(.other)
              isOtherIdentityPromptPresented = true
            } else {
              viewModel.selectParentIdentity(identity)
            }
          }
          .accessibilityIdentifier("onboarding.parent.\(identity.rawValue)")
        }
      }
    }
  }

  private var childDetailsStep: some View {
    stepContainer(
      title: "孩子的性别与生日",
      actionTitle: "下一步",
      action: advance
    ) {
      VStack(spacing: ShiguangTheme.Spacing.lg) {
        HStack(spacing: ShiguangTheme.Spacing.lg) {
          ForEach(ChildSex.allCases, id: \.self) { sex in
            sexCard(sex)
          }
        }

        Rectangle()
          .fill(ShiguangTheme.Warm.accent)
          .frame(height: 3)

        VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.sm) {
          Text("出生日期")
            .font(ShiguangTheme.Typography.sectionTitle)
            .foregroundStyle(ShiguangTheme.Warm.ink)

          DatePicker(
            "出生日期",
            selection: Binding(
              get: { viewModel.birthday ?? viewModel.suggestedBirthday },
              set: { viewModel.birthday = $0 }
            ),
            in: ...viewModel.maximumBirthday,
            displayedComponents: .date
          )
          .labelsHidden()
          .datePickerStyle(.wheel)
          .frame(maxWidth: .infinity)
          .accessibilityIdentifier("onboarding.birthday")
        }
      }
      .onAppear {
        viewModel.selectSuggestedBirthdayIfNeeded()
      }
    }
  }

  private var measurementsStep: some View {
    VStack(spacing: 0) {
      VStack(spacing: ShiguangTheme.Spacing.xxl) {
        measurementControl(
          question: "您孩子的身高是？",
          value: Binding(
            get: { viewModel.heightCentimeters ?? 80 },
            set: { viewModel.heightCentimeters = $0 }
          ),
          range: 40...220,
          step: 1,
          majorInterval: 10,
          unit: "cm",
          identifier: "onboarding.height"
        )

        measurementControl(
          question: "您孩子的体重是？",
          value: Binding(
            get: { viewModel.weightKilograms ?? 30 },
            set: { viewModel.weightKilograms = $0 }
          ),
          range: 2...200,
          step: 0.5,
          majorInterval: 10,
          unit: "kg",
          identifier: "onboarding.weight"
        )
      }
      .padding(.top, ShiguangTheme.Spacing.xl)

      Spacer(minLength: ShiguangTheme.Spacing.lg)

      if let validationMessage = viewModel.validationMessage {
        Text(validationMessage)
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.accentPressed)
          .frame(maxWidth: .infinity, alignment: .leading)
          .accessibilityIdentifier("onboarding.validationMessage")
      }

      Text("＊设置的信息仅自己可见")
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, ShiguangTheme.Spacing.sm)

      yellowPrimaryButton(
        title: "下一步",
        identifier: "onboarding.continue",
        action: advance
      )
    }
    .padding(.horizontal, ShiguangTheme.Spacing.page)
    .padding(.bottom, ShiguangTheme.Spacing.lg)
  }

  private var completedStep: some View {
    VStack(spacing: ShiguangTheme.Spacing.lg) {
      Spacer()

      Image(systemName: "checkmark")
        .font(.system(size: 32, weight: .bold))
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(width: 76, height: 76)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Circle())

      Text("资料已准备完成")
        .font(.title2.weight(.semibold))
        .foregroundStyle(ShiguangTheme.Warm.ink)

      Text("资料仅用于为您生成专属成长记录。")
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)

      yellowPrimaryButton(
        title: "进入时光轴",
        identifier: "onboarding.enterTimeline",
        isDisabled: viewModel.completedProfile == nil
      ) {
        guard let profile = viewModel.completedProfile else {
          return
        }
        onCompleted(profile)
      }
      .padding(.horizontal, ShiguangTheme.Spacing.lg)

      Spacer()
    }
  }

  private func stepContainer<Content: View>(
    title: String,
    actionTitle: String,
    action: @escaping () -> Void,
    @ViewBuilder content: () -> Content
  ) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.lg) {
        Text(title)
          .font(.title2.weight(.semibold))
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .frame(maxWidth: .infinity, alignment: .center)
          .padding(.top, ShiguangTheme.Spacing.lg)

        content()

        Spacer(minLength: ShiguangTheme.Spacing.xxl)

        if let validationMessage = viewModel.validationMessage {
          Text(validationMessage)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .accessibilityIdentifier("onboarding.validationMessage")
        }

        Text("＊设置的信息仅自己可见")
          .font(ShiguangTheme.Typography.caption)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)

        yellowPrimaryButton(
          title: actionTitle,
          identifier: "onboarding.continue",
          action: action
        )
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .padding(.bottom, ShiguangTheme.Spacing.lg)
    }
    .scrollBounceBehavior(.basedOnSize)
  }

  private func selectionCard(
    title: String,
    imageName: String,
    isSelected: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: ShiguangTheme.Spacing.md) {
        Image(imageName)
          .resizable()
          .scaledToFit()
          .frame(width: 56, height: 56)
          .background(ShiguangTheme.Warm.accentSoft)
          .clipShape(Circle())
          .accessibilityHidden(true)

        Text(title)
          .font(ShiguangTheme.Typography.bodyEmphasized)
          .foregroundStyle(ShiguangTheme.Warm.ink)

        Spacer()

        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
          .foregroundStyle(
            isSelected
              ? ShiguangTheme.Warm.accentPressed
              : ShiguangTheme.Warm.tertiaryInk
          )
      }
      .padding(ShiguangTheme.Spacing.md)
      .frame(maxWidth: .infinity)
      .background(
        isSelected
          ? ShiguangTheme.Warm.accentSoft
          : ShiguangTheme.Warm.canvasRaised
      )
      .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
      .contentShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private func yellowPrimaryButton(
    title: String,
    identifier: String,
    isDisabled: Bool = false,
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
    .disabled(isDisabled)
    .opacity(isDisabled ? 0.55 : 1)
    .accessibilityIdentifier(identifier)
  }

  private func sexCard(_ sex: ChildSex) -> some View {
    let isSelected = viewModel.childSex == sex

    return Button {
      viewModel.childSex = sex
    } label: {
      VStack(spacing: ShiguangTheme.Spacing.sm) {
        Image(sex == .girl ? "onboarding-girl" : "onboarding-boy")
          .resizable()
          .scaledToFit()
          .padding(4)
          .frame(width: 88, height: 88)
          .background(
            isSelected
              ? ShiguangTheme.Warm.accent
              : ShiguangTheme.Warm.accentSoft
          )
          .clipShape(Circle())
          .accessibilityLabel("\(sex.title)图标")
          .accessibilityIdentifier("onboarding.sex.\(sex.rawValue).icon")

        Text(sex.title)
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }
      .frame(maxWidth: .infinity)
      .contentShape(Rectangle())
      .accessibilityElement(children: .contain)
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier("onboarding.sex.\(sex.rawValue)")
  }

  private func measurementControl(
    question: String,
    value: Binding<Double>,
    range: ClosedRange<Double>,
    step: Double,
    majorInterval: Double,
    unit: String,
    identifier: String
  ) -> some View {
    VStack(spacing: ShiguangTheme.Spacing.md) {
      Text(question)
        .font(ShiguangTheme.Typography.sectionTitle)
        .foregroundStyle(ShiguangTheme.Warm.ink)

      HStack(alignment: .firstTextBaseline, spacing: ShiguangTheme.Spacing.xs) {
        Text(formattedMeasurementValue(value.wrappedValue))
          .font(.title.weight(.bold))
        Text(unit)
          .font(ShiguangTheme.Typography.bodyEmphasized)
      }
      .foregroundStyle(ShiguangTheme.Warm.accentPressed)

      MeasurementRuler(
        value: value,
        range: range,
        step: step,
        majorInterval: majorInterval,
        accessibilityLabel: question,
        accessibilityIdentifier: identifier
      )
    }
  }

  private func formattedMeasurementValue(_ value: Double) -> String {
    let fractionDigits = value == value.rounded() ? 0 : 1
    return value.formatted(.number.precision(.fractionLength(fractionDigits)))
  }

  private var progressText: String {
    switch viewModel.step {
    case .parentIdentity:
      "1 / 3"
    case .childDetails:
      "2 / 3"
    case .measurements, .completed:
      "3 / 3"
    }
  }

  private func advance() {
    _ = viewModel.advance()
  }
}

#Preview("Onboarding · parent identity") {
  OnboardingFlowView(
    viewModel: OnboardingViewModel(
      today: { Date(timeIntervalSince1970: 1_800_000_000) }
    )
  )
}

#Preview("Onboarding · child details") {
  let viewModel = OnboardingViewModel(
    today: { Date(timeIntervalSince1970: 1_800_000_000) }
  )
  viewModel.parentIdentity = .mother
  _ = viewModel.advance()
  viewModel.childSex = .girl
  viewModel.birthday = Date(timeIntervalSince1970: 1_700_000_000)
  return OnboardingFlowView(viewModel: viewModel)
}

#Preview("Onboarding · measurements") {
  let viewModel = OnboardingViewModel(
    today: { Date(timeIntervalSince1970: 1_800_000_000) }
  )
  viewModel.parentIdentity = .father
  _ = viewModel.advance()
  viewModel.childSex = .boy
  viewModel.birthday = Date(timeIntervalSince1970: 1_700_000_000)
  _ = viewModel.advance()
  return OnboardingFlowView(viewModel: viewModel)
}
