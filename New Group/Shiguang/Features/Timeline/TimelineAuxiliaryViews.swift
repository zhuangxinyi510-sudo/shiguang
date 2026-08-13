import PhotosUI
import SwiftUI
import UIKit

// Hallmark · pre-emit critique: P5 H4 E5 S5 R5 V4
struct TimelineSearchView: View {
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var query = ""
  @State private var selectedRecord: GrowthRecord?

  private var results: [GrowthRecord] {
    viewModel.records.filter {
      TimelineRecordPresentation.matchesSearch($0, query: query)
    }
  }

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      VStack(spacing: 0) {
        HStack {
          Button { dismiss() } label: {
            Image(systemName: "xmark")
              .font(.system(size: 13, weight: .medium))
              .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
          }
          .accessibilityLabel("关闭")
          Spacer()
          Text("搜索记录").font(ShiguangTheme.Typography.navigationTitle)
          Spacer()
          Color.clear.frame(width: 44)
        }
        .padding(.horizontal, ShiguangTheme.Spacing.page)
        .frame(height: ShiguangTheme.Size.topBar)

        HStack(spacing: ShiguangTheme.Spacing.sm) {
          Image(systemName: "magnifyingglass")
          TextField("搜索文字、人物或标题", text: $query)
            .textInputAutocapitalization(.never)
            .accessibilityIdentifier("timeline.searchField")
          if !query.isEmpty {
            Button("清除") { query = "" }
              .font(ShiguangTheme.Typography.caption)
          }
        }
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .padding(.horizontal, ShiguangTheme.Spacing.md)
        .frame(minHeight: 46)
        .background(ShiguangTheme.Warm.controlFill)
        .clipShape(Capsule())
        .padding(.horizontal, ShiguangTheme.Spacing.page)

        if results.isEmpty {
          Spacer()
          Text("没有找到匹配记录")
            .font(ShiguangTheme.Typography.callout)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
          Spacer()
        } else {
          List(results) { record in
            Button {
              selectedRecord = record
            } label: {
              VStack(alignment: .leading, spacing: 4) {
                Text(TimelineRecordPresentation.primaryText(for: record))
                  .font(ShiguangTheme.Typography.bodyEmphasized)
                Text(TimelineDatePresentation.fullDate(record.createdAt))
                  .font(ShiguangTheme.Typography.caption)
                  .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              }
              .frame(maxWidth: .infinity, alignment: .leading)
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(ShiguangTheme.Warm.canvas)
            .accessibilityIdentifier("search.result.\(record.id.uuidString)")
          }
          .scrollContentBackground(.hidden)
        }
      }
      .padding(.top, ShiguangTheme.Spacing.sm)
    }
    .sheet(item: $selectedRecord) { record in
      GrowthRecordDetailView(record: record, viewModel: viewModel)
    }
  }
}

struct TimelinePickerView: View {
  @Binding var selection: String
  @Environment(\.dismiss) private var dismiss
  private let options = ["第一次", "时光轴"]

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("选择视图")
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .padding(.horizontal, 12)
        .padding(.top, 10)

      ForEach(options, id: \.self) { option in
        Button {
          selection = option
          dismiss()
        } label: {
          HStack(spacing: 8) {
            Text(option)
              .font(ShiguangTheme.Typography.bodyEmphasized)
            Spacer()
            if selection == option {
              Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .semibold))
            }
          }
          .foregroundStyle(ShiguangTheme.Warm.ink)
          .padding(.horizontal, 12)
          .frame(width: 176, height: 42, alignment: .leading)
          .background(selection == option ? ShiguangTheme.Warm.accentSoft : Color.clear)
          .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
      }
    }
    .padding(10)
    .background(.ultraThinMaterial)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 24, style: .continuous)
        .stroke(Color.white.opacity(0.55), lineWidth: 0.8)
    }
    .shadow(color: Color.black.opacity(0.12), radius: 24, y: 10)
    .presentationBackground(.ultraThinMaterial)
    .presentationCornerRadius(24)
  }
}

struct TimelineDrawerView: View {
  let records: [GrowthRecord]
  @Binding var personalProfile: PersonalProfile
  let onDismiss: () -> Void
  @State private var destination: DrawerDestination?
  @State private var isStatsPresented = false
  @State private var isProfilePresented = false
  @State private var isFamilyPresented = false
  @State private var notice: String?
  @State private var monthOffset = 0

  init(
    records: [GrowthRecord] = [],
    personalProfile: Binding<PersonalProfile> = .constant(.empty),
    onDismiss: @escaping () -> Void = {}
  ) {
    self.records = records
    _personalProfile = personalProfile
    self.onDismiss = onDismiss
  }

  var body: some View {
    ZStack(alignment: .topLeading) {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      if let destination {
        switch destination {
        case .stages: GrowthStagesView()
        case .stats: TimelineStatsView(records: records)
        case .profile: ProfileView(profile: $personalProfile)
        case .family: FamilyCollaborationView()
        }
      } else {
        ScrollView(showsIndicators: false) {
          VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: ShiguangTheme.Spacing.sm) {
              SidebarCollageAvatar()
              VStack(alignment: .leading, spacing: 3) {
                Text("棉花糖")
                  .font(ShiguangTheme.Typography.navigationTitle)
                Text("小乐妈妈")
                  .font(ShiguangTheme.Typography.caption)
                  .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              }
              Spacer()
              Button(action: { isProfilePresented = true }) {
                Image(systemName: "person.crop.circle")
                  .font(.system(size: 17, weight: .medium))
                  .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
              }
              .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              .accessibilityLabel("个人中心")
            }
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .padding(.bottom, 14)

            HStack {
              drawerMetric(value: "6个月4天", label: "")
              drawerMetric(value: "8.4kg", label: "")
              drawerMetric(value: "78cm", label: "")
            }
            .padding(.bottom, 18)

            drawerCalendarCard

            drawerGroup {
              drawerButton("互动消息", icon: "ellipsis.bubble") { notice = "暂无新的互动消息" }
              drawerButton("家人协作", icon: "person.2", trailing: "3个家人") { isFamilyPresented = true }
            }
            drawerGroup {
              drawerButton("在线评价", icon: "message") { notice = "感谢你的反馈，评价功能即将开放" }
              drawerButton("安全中心", icon: "checkmark.shield") { notice = "本地记录保护已开启" }
              drawerButton("关于我们", icon: "info.circle") { notice = "拾光星球 · 记录每一次成长" }
            }

          }
          .padding(.horizontal, 18)
          .padding(.top, 54)
        }
      }
    }
    .frame(width: 322)
    .background(ShiguangTheme.Warm.canvas)
    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    .ignoresSafeArea(edges: .vertical)
    .fullScreenCover(isPresented: $isStatsPresented, onDismiss: dismissDrawer) {
      TimelineStatsView(records: records)
    }
    .sheet(isPresented: $isProfilePresented, onDismiss: dismissDrawer) {
      ProfileView(profile: $personalProfile)
    }
    .sheet(isPresented: $isFamilyPresented, onDismiss: dismissDrawer) {
      FamilyCollaborationView()
    }
    .alert("拾光星球", isPresented: Binding(
      get: { notice != nil },
      set: { if !$0 { notice = nil } }
    )) {
      Button("知道了", role: .cancel) { notice = nil }
    } message: {
      Text(notice ?? "")
    }
  }

  private func dismissDrawer() {
    withAnimation(ShiguangTheme.Motion.quick) {
      onDismiss()
    }
  }

  private var drawerCalendarCard: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        drawerCountMetric(value: "\(records.count)", label: "全部记录")
        drawerCountMetric(value: "\(recordDays.count)", label: "累计天数")
        drawerCountMetric(
          value: "\(TimelineRecordPresentation.distinctTagCount(in: records))",
          label: "标签"
        )
      }
      HStack {
        Button { monthOffset -= 1 } label: {
          Image(systemName: "chevron.left")
            .font(.system(size: 12, weight: .semibold))
            .frame(width: 32, height: 32)
        }
        .accessibilityLabel("上个月")
        Spacer()
        Text(TimelineDatePresentation.yearMonth(sidebarDisplayDate))
          .font(ShiguangTheme.Typography.label)
          .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        Spacer()
        Button { monthOffset += 1 } label: {
          Image(systemName: "chevron.right")
            .font(.system(size: 12, weight: .semibold))
            .frame(width: 32, height: 32)
        }
        .accessibilityLabel("下个月")
      }
      .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
        ForEach(Array(calendarDays(for: sidebarDisplayDate).enumerated()), id: \.offset) { _, day in
          if let day {
            Text("\(day)")
              .font(ShiguangTheme.Typography.caption)
              .frame(width: 28, height: 28)
              .background(recordedDays(in: sidebarDisplayDate).contains(day) ? ShiguangTheme.Warm.accent : ShiguangTheme.Warm.controlFill)
              .clipShape(RoundedRectangle(cornerRadius: 8))
          } else {
            Color.clear.frame(height: 28)
          }
        }
      }
    }
    .padding(16)
    .background(ShiguangTheme.Warm.paper)
    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    .overlay {
      Button {
        isStatsPresented = true
      } label: {
        Color.clear
          .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
      }
      .buttonStyle(.plain)
      .accessibilityLabel("打开记录日历")
      .accessibilityIdentifier("timeline.calendarSummary")
    }
    .padding(.bottom, 16)
  }

  private var sidebarDisplayDate: Date {
    let base = Date()
    return sidebarCalendar.date(byAdding: .month, value: monthOffset, to: base) ?? base
  }
  private var sidebarCalendar: Calendar { .shiguang }
  private var recordDays: Set<Date> {
    Set(records.map { sidebarCalendar.startOfDay(for: $0.createdAt) })
  }
  private func recordedDays(in monthDate: Date) -> Set<Int> {
    let year = sidebarCalendar.component(.year, from: monthDate)
    let month = sidebarCalendar.component(.month, from: monthDate)
    return Set(records.compactMap {
      guard sidebarCalendar.component(.year, from: $0.createdAt) == year,
            sidebarCalendar.component(.month, from: $0.createdAt) == month else { return nil }
      return sidebarCalendar.component(.day, from: $0.createdAt)
    })
  }
  private func calendarDays(for monthDate: Date) -> [Int?] {
    guard let range = sidebarCalendar.range(of: .day, in: .month, for: monthDate),
          let first = sidebarCalendar.date(from: sidebarCalendar.dateComponents([.year, .month], from: monthDate)) else { return [] }
    let offset = sidebarCalendar.component(.weekday, from: first) - 1
    return Array(repeating: nil, count: offset) + range.map(Optional.some)
  }

  private func drawerGroup(@ViewBuilder content: () -> some View) -> some View {
    VStack(spacing: 0, content: content)
      .padding(.vertical, 6)
      .background(ShiguangTheme.Warm.paper)
      .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
      .padding(.bottom, 16)
  }

  private func drawerMetric(value: String, label: String) -> some View {
    VStack(spacing: 2) {
      Text(value)
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.accentPressed)
      if !label.isEmpty {
        Text(label).font(ShiguangTheme.Typography.caption).foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      }
    }
    .frame(maxWidth: .infinity)
  }

  private func drawerCountMetric(value: String, label: String) -> some View {
    VStack(spacing: 2) {
      Text(value).font(ShiguangTheme.Typography.metric)
      Text(label)
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
    }
    .frame(maxWidth: .infinity)
  }

  private func drawerButton(
    _ title: String,
    icon: String,
    accessibilityLabel: String? = nil,
    trailing: String? = nil,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: ShiguangTheme.Spacing.md) {
        Image(systemName: icon).frame(width: 26)
        Text(title)
        Spacer()
        if let trailing {
          Text(trailing)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(ShiguangTheme.Warm.accentSoft)
            .clipShape(Capsule())
        }
        Image(systemName: "chevron.right")
          .font(.system(size: 11, weight: .semibold))
      }
      .foregroundStyle(ShiguangTheme.Warm.ink)
      .frame(height: 56)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, ShiguangTheme.Spacing.page)
      .contentShape(Rectangle())
    }
    .buttonStyle(ShiguangPressButtonStyle())
    .accessibilityLabel(accessibilityLabel ?? title)
  }
}

private struct SidebarCollageAvatar: View {
  private let assets = ["moment-smile", "moment-hat", "moment-chocolate", "moment-smile"]

  var body: some View {
    LazyVGrid(columns: [GridItem(.flexible(), spacing: 0), GridItem(.flexible(), spacing: 0)], spacing: 0) {
      ForEach(Array(assets.enumerated()), id: \.offset) { _, asset in
        Image(asset)
          .resizable()
          .scaledToFill()
          .frame(width: 29, height: 29)
          .clipped()
      }
    }
    .frame(width: 58, height: 58)
    .clipShape(Circle())
  }
}

private enum DrawerDestination {
  case stages, stats, profile, family
}

private struct GrowthStagesView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var selectedStage = "0–6个月"
  private let stages = ["0–6个月", "6–12个月", "12–24个月", "24–36个月", "36–48个月"]

  var body: some View {
    auxiliarySurface(title: "成长阶段", dismiss: dismiss) {
      VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.md) {
        Text("选择孩子当前的成长阶段")
          .font(ShiguangTheme.Typography.sectionTitle)
        ForEach(stages, id: \.self) { stage in
          Button {
            selectedStage = stage
          } label: {
            HStack {
              Text(stage)
              Spacer()
              Image(systemName: selectedStage == stage ? "checkmark.circle.fill" : "circle")
            }
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .padding(ShiguangTheme.Spacing.md)
            .background(selectedStage == stage ? ShiguangTheme.Warm.accentSoft : ShiguangTheme.Warm.paper)
            .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
          }
          .accessibilityIdentifier(stage == stages.first ? "growthStages.first" : "growthStages.\(stage)")
        }
      }
    }
  }
}

private struct ProfileView: View {
  @Environment(\.dismiss) private var dismiss
  @Binding var profile: PersonalProfile
  @State private var isEditing = false
  @State private var draftName = ""
  @State private var draftPhoneNumber = ""
  @State private var draftAddress = ""
  @State private var draftEmail = ""
  @State private var draftGender: PersonalProfile.Gender = .unspecified
  @State private var draftBirthday: Date?
  @State private var draftOccupation = ""
  @State private var draftBio = ""
  @State private var isBirthdayEditorPresented = false
  @State private var draftAvatarData: Data?
  @State private var selectedAvatarItem: PhotosPickerItem?
  @State private var validationMessage: String?

  var body: some View {
    auxiliarySurface(title: "个人中心", dismiss: dismiss) {
      VStack(spacing: ShiguangTheme.Spacing.lg) {
        avatarEditor

        if isEditing {
          VStack(spacing: ShiguangTheme.Spacing.sm) {
            profileTextField(
              title: "姓名",
              placeholder: "请输入姓名",
              text: $draftName,
              identifier: "profile.name"
            )
            profileTextField(
              title: "手机号",
              placeholder: "请输入手机号",
              text: $draftPhoneNumber,
              identifier: "profile.phone",
              keyboardType: .phonePad
            )
            profileTextField(
              title: "地址",
              placeholder: "请输入常住地址",
              text: $draftAddress,
              identifier: "profile.address"
            )
            profileTextField(
              title: "邮箱",
              placeholder: "请输入邮箱（选填）",
              text: $draftEmail,
              identifier: "profile.email",
              keyboardType: .emailAddress,
              textContentType: .emailAddress
            )
            profileTextField(
              title: "职业",
              placeholder: "请输入职业（选填）",
              text: $draftOccupation,
              identifier: "profile.occupation"
            )
            genderEditor
            birthdayEditor
            bioEditor
          }
        } else {
          VStack(spacing: 0) {
            profileRow(icon: "person", title: "姓名", value: profile.name)
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(
              icon: "phone",
              title: "手机号",
              value: profile.phoneNumber.isEmpty ? "未填写" : profile.phoneNumber
            )
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(
              icon: "mappin.and.ellipse",
              title: "地址",
              value: profile.address.isEmpty ? "未填写" : profile.address
            )
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(
              icon: "envelope",
              title: "邮箱",
              value: profile.email.isEmpty ? "未填写" : profile.email
            )
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(icon: "person.text.rectangle", title: "性别", value: profile.gender.rawValue)
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(icon: "birthday.cake", title: "生日", value: birthdayText(profile.birthday))
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(
              icon: "briefcase",
              title: "职业",
              value: profile.occupation.isEmpty ? "未填写" : profile.occupation
            )
            Divider().overlay(ShiguangTheme.Warm.rule)
            profileRow(
              icon: "text.quote",
              title: "个人简介",
              value: profile.bio.isEmpty ? "未填写" : profile.bio
            )
          }
          .padding(.horizontal, ShiguangTheme.Spacing.md)
          .background(ShiguangTheme.Warm.paper)
          .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.control))
        }

        if let validationMessage {
          Text(validationMessage)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("profile.validationMessage")
        }

        Button {
          isEditing ? saveProfile() : beginEditing()
        } label: {
          Text(isEditing ? "保存资料" : "编辑资料")
            .font(ShiguangTheme.Typography.bodyEmphasized)
            .foregroundStyle(ShiguangTheme.Warm.ink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(ShiguangTheme.Warm.accent)
            .clipShape(Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(ShiguangPressButtonStyle())
        .accessibilityIdentifier(isEditing ? "profile.save" : "profile.edit")
      }
    }
  }

  @ViewBuilder
  private var profileAvatar: some View {
    if let data = isEditing ? draftAvatarData : profile.avatarData,
       let image = UIImage(data: data) {
      Image(uiImage: image)
        .resizable()
        .scaledToFill()
    } else {
      SidebarCollageAvatar()
    }
  }

  private var avatarEditor: some View {
    VStack(spacing: ShiguangTheme.Spacing.sm) {
      profileAvatar
        .frame(width: 96, height: 96)
        .clipShape(Circle())
        .overlay {
          Circle().stroke(ShiguangTheme.Warm.paper, lineWidth: 4)
        }
        .shadow(color: ShiguangTheme.Warm.shadow, radius: 10, y: 4)

      if isEditing {
        PhotosPicker(selection: $selectedAvatarItem, matching: .images) {
          Text("更换头像")
            .font(ShiguangTheme.Typography.label)
            .foregroundStyle(ShiguangTheme.Warm.accentPressed)
            .padding(.horizontal, ShiguangTheme.Spacing.md)
            .frame(minHeight: ShiguangTheme.Size.minimumTap)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("profile.avatarPicker")
        .onChange(of: selectedAvatarItem) { _, item in
          guard let item else { return }
          Task {
            draftAvatarData = try? await item.loadTransferable(type: Data.self)
          }
        }
      } else {
        Text(profile.name)
          .font(ShiguangTheme.Typography.sectionTitle)
          .foregroundStyle(ShiguangTheme.Warm.ink)
      }
    }
  }

  private func profileTextField(
    title: String,
    placeholder: String,
    text: Binding<String>,
    identifier: String,
    keyboardType: UIKeyboardType = .default,
    textContentType: UITextContentType? = nil
  ) -> some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
      Text(title)
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      TextField(placeholder, text: text)
        .keyboardType(keyboardType)
        .textContentType(textContentType ?? (title == "手机号" ? .telephoneNumber : nil))
        .padding(.horizontal, ShiguangTheme.Spacing.md)
        .frame(minHeight: 50)
        .background(ShiguangTheme.Warm.paper)
        .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
        .overlay {
          RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small)
            .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
        }
        .accessibilityIdentifier(identifier)
    }
  }

  private var genderEditor: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
      Text("性别")
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      Picker("性别", selection: $draftGender) {
        ForEach(PersonalProfile.Gender.allCases) { gender in
          Text(gender.rawValue).tag(gender)
        }
      }
      .pickerStyle(.menu)
      .tint(ShiguangTheme.Warm.ink)
      .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
      .padding(.horizontal, ShiguangTheme.Spacing.md)
      .background(ShiguangTheme.Warm.paper)
      .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
      .contentShape(Rectangle())
      .accessibilityIdentifier("profile.gender")
    }
  }

  private var birthdayEditor: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
      Text("生日")
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)

      Button {
        draftBirthday = draftBirthday ?? Calendar.shiguang.date(
          from: DateComponents(year: 1990, month: 1, day: 1)
        )
        isBirthdayEditorPresented.toggle()
      } label: {
        HStack {
          Text(birthdayText(draftBirthday))
          Spacer()
          Image(systemName: "calendar")
        }
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .padding(.horizontal, ShiguangTheme.Spacing.md)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(ShiguangTheme.Warm.paper)
        .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
        .contentShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
      }
      .buttonStyle(.plain)
      .accessibilityIdentifier("profile.birthday")

      if isBirthdayEditorPresented, let birthday = draftBirthday {
        DatePicker(
          "选择生日",
          selection: Binding(
            get: { birthday },
            set: { draftBirthday = $0 }
          ),
          in: ...Date(),
          displayedComponents: .date
        )
        .datePickerStyle(.compact)
        .accessibilityIdentifier("profile.birthdayPicker")
      }
    }
  }

  private var bioEditor: some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xs) {
      Text("个人简介")
        .font(ShiguangTheme.Typography.label)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
      TextEditor(text: $draftBio)
        .frame(minHeight: 96)
        .padding(ShiguangTheme.Spacing.sm)
        .scrollContentBackground(.hidden)
        .background(ShiguangTheme.Warm.paper)
        .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small))
        .overlay {
          RoundedRectangle(cornerRadius: ShiguangTheme.Radius.small)
            .stroke(ShiguangTheme.Warm.rule, lineWidth: 1)
        }
        .accessibilityIdentifier("profile.bio")
    }
  }

  private func profileRow(icon: String, title: String, value: String) -> some View {
    HStack(spacing: ShiguangTheme.Spacing.md) {
      Image(systemName: icon)
        .font(.system(size: 16, weight: .medium))
        .foregroundStyle(ShiguangTheme.Warm.accentPressed)
        .frame(width: 24)
      Text(title)
        .font(ShiguangTheme.Typography.body)
        .foregroundStyle(ShiguangTheme.Warm.ink)
      Spacer()
      Text(value)
        .font(ShiguangTheme.Typography.callout)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .lineLimit(2)
        .multilineTextAlignment(.trailing)
    }
    .frame(minHeight: 58)
  }

  private func beginEditing() {
    draftName = profile.name
    draftPhoneNumber = profile.phoneNumber
    draftAddress = profile.address
    draftEmail = profile.email
    draftGender = profile.gender
    draftBirthday = profile.birthday
    draftOccupation = profile.occupation
    draftBio = profile.bio
    isBirthdayEditorPresented = false
    draftAvatarData = profile.avatarData
    validationMessage = nil
    isEditing = true
  }

  private func saveProfile() {
    do {
      profile = try profile.updating(
        name: draftName,
        phoneNumber: draftPhoneNumber,
        address: draftAddress,
        email: draftEmail,
        gender: draftGender,
        birthday: draftBirthday,
        occupation: draftOccupation,
        bio: draftBio,
        avatarData: draftAvatarData
      )
      validationMessage = nil
      isEditing = false
    } catch PersonalProfile.ValidationError.emptyName {
      validationMessage = "请输入姓名"
    } catch PersonalProfile.ValidationError.invalidPhoneNumber {
      validationMessage = "请输入正确的 11 位手机号"
    } catch PersonalProfile.ValidationError.invalidEmail {
      validationMessage = "请输入正确的邮箱地址"
    } catch {
      validationMessage = "资料暂时无法保存，请稍后重试"
    }
  }

  private func birthdayText(_ birthday: Date?) -> String {
    guard let birthday else { return "未填写" }
    return birthday.formatted(
      .dateTime.year().month(.twoDigits).day(.twoDigits).locale(Locale(identifier: "zh_CN"))
    )
  }
}

private struct FamilyCollaborationView: View {
  private struct FamilyMember: Identifiable {
    let id: String
    let name: String
    let detail: String
    let isPending: Bool
  }

  private let members = [
    FamilyMember(id: "mother", name: "妈妈", detail: "已加入", isPending: false),
    FamilyMember(id: "father", name: "爸爸", detail: "已加入", isPending: false),
    FamilyMember(id: "grandfather", name: "爷爷", detail: "已加入", isPending: false),
    FamilyMember(id: "grandmother", name: "奶奶", detail: "邀请中", isPending: true),
  ]

  @Environment(\.dismiss) private var dismiss
  @State private var phone = ""
  @State private var invited = false

  var body: some View {
    auxiliarySurface(title: "家庭协作", dismiss: dismiss) {
      VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.md) {
        Text("家庭成员")
          .font(ShiguangTheme.Typography.sectionTitle)

        ForEach(members) { member in
          HStack(spacing: ShiguangTheme.Spacing.md) {
            Image(systemName: "person.crop.circle.fill")
              .font(.system(size: 30, weight: .regular))
              .foregroundStyle(ShiguangTheme.Warm.accentPressed)
              .accessibilityHidden(true)

            Text(member.name)
              .font(ShiguangTheme.Typography.bodyEmphasized)
              .foregroundStyle(ShiguangTheme.Warm.ink)

            Spacer()

            Text(member.detail)
              .font(ShiguangTheme.Typography.caption)
              .foregroundStyle(
                member.isPending
                  ? ShiguangTheme.Warm.accentPressed
                  : ShiguangTheme.Warm.tertiaryInk
              )
          }
          .padding(.horizontal, ShiguangTheme.Spacing.md)
          .frame(minHeight: 62)
          .background(ShiguangTheme.Warm.paper)
          .clipShape(RoundedRectangle(cornerRadius: ShiguangTheme.Radius.card, style: .continuous))
          .shadow(color: ShiguangTheme.Warm.faintShadow, radius: 8, y: 3)
          .accessibilityIdentifier("family.member.\(member.id)")
        }

        Text("邀请家人一起记录")
          .font(ShiguangTheme.Typography.sectionTitle)
        TextField("手机号或邀请备注", text: $phone)
          .textFieldStyle(.roundedBorder)
          .keyboardType(.phonePad)
        Button(invited ? "已发送邀请" : "发送邀请") {
          guard !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
          invited = true
        }
        .disabled(phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || invited)
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(maxWidth: .infinity, minHeight: 50)
        .background(ShiguangTheme.Warm.accent)
        .clipShape(Capsule())
        if invited {
          Text("邀请已保存在本地演示状态。")
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("family.collaboration")
    }
  }
}

private func auxiliarySurface<Content: View>(
  title: String,
  dismiss: DismissAction,
  @ViewBuilder content: () -> Content
) -> some View {
  ZStack {
    ShiguangTheme.Warm.canvas.ignoresSafeArea()
    VStack(spacing: 0) {
      HStack {
        Button(action: dismiss.callAsFunction) {
          Image(systemName: "xmark")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
            .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
        }
        .accessibilityLabel("关闭")
        Spacer()
        Text(title).font(ShiguangTheme.Typography.navigationTitle)
        Spacer()
        Color.clear.frame(width: ShiguangTheme.Size.minimumTap)
      }
      .foregroundStyle(ShiguangTheme.Warm.ink)
      .frame(height: ShiguangTheme.Size.topBar)
      ScrollView {
        content()
          .padding(.horizontal, ShiguangTheme.Spacing.page)
          .padding(.vertical, ShiguangTheme.Spacing.lg)
      }
    }
  }
}

struct TimelineMoreView: View {
  // Hallmark · pre-emit critique: P5 H5 E5 S5 R5 V4
  @ObservedObject var viewModel: TimelineViewModel
  @Environment(\.dismiss) private var dismiss
  @State private var message: String?
  @State private var isAutomaticReviewConsentPresented = false
  @AppStorage("ai.notePrivacyConsent.v1") private var hasAIPrivacyConsent = false
  @AppStorage("ai.automaticReview.enabled") private var automaticReviewEnabled = false
  @AppStorage("ai.automaticReviewPrivacyConsent.v1") private var hasAutomaticReviewPrivacyConsent = false
  @AppStorage("anniversaryReminders.enabled") private var anniversaryRemindersEnabled = false

  var body: some View {
    ZStack {
      ShiguangTheme.Warm.canvas.ignoresSafeArea()
      VStack(spacing: ShiguangTheme.Spacing.md) {
        HStack {
          Button { dismiss() } label: {
            Image(systemName: "xmark")
              .font(.system(size: 13, weight: .medium))
              .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
              .frame(width: ShiguangTheme.Size.minimumTap, height: ShiguangTheme.Size.minimumTap)
          }
          .accessibilityLabel("关闭")
          Spacer()
          Text("更多").font(ShiguangTheme.Typography.navigationTitle)
          Spacer()
          Color.clear.frame(width: 44)
        }
        .foregroundStyle(ShiguangTheme.Warm.ink)
        .frame(height: ShiguangTheme.Size.topBar)

        ShareLink(item: exportText, subject: Text("拾光星球数据")) {
          optionRow(icon: "square.and.arrow.up", title: "导出数据")
        }
        .accessibilityIdentifier("导出数据")
        Button {
          message = "隐私保护已开启：记录保存在本机。"
        } label: {
          optionRow(icon: "lock.shield", title: "隐私与安全")
        }
        settingsToggleSection(
          icon: "sparkles.rectangle.stack",
          title: "自动回顾",
          description: "开启后，会把最近一个完整月份的笔记文字发送到你的 AI 服务生成回顾；不会发送照片、音频或联系方式。",
          isOn: automaticReviewBinding,
          accessibilityIdentifier: "settings.automaticReview"
        )

        settingsToggleSection(
          icon: "calendar.badge.clock",
          title: "周年提醒",
          description: "开启后，会把标记为“第一次”的成长记录写入系统日历，并在周年当天提醒。",
          isOn: anniversaryReminderBinding,
          accessibilityIdentifier: "settings.anniversaryReminders"
        )
        if let message {
          Text(message)
            .font(ShiguangTheme.Typography.caption)
            .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
            .padding(.top, ShiguangTheme.Spacing.sm)
        }
        Spacer()
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
    }
    .alert("开启自动回顾", isPresented: $isAutomaticReviewConsentPresented) {
      Button("取消", role: .cancel) {}
      Button("同意并开启") {
        hasAutomaticReviewPrivacyConsent = true
        automaticReviewEnabled = true
        message = "已开启：进入应用时会为最近一个完整月份生成一次回顾。"
      }
    } message: {
      Text("会把最近一个完整月份的多条笔记标题和正文发送到你的 AI 服务，最多 12000 字；不会发送照片、音频、手机号或联系方式。")
    }
  }

  private func optionRow(icon: String, title: String) -> some View {
    HStack(spacing: ShiguangTheme.Spacing.md) {
      Image(systemName: icon).frame(width: 28)
      Text(title)
        .accessibilityIdentifier(title)
      Spacer()
      Image(systemName: "chevron.right")
        .font(.system(size: 11, weight: .semibold))
    }
    .foregroundStyle(ShiguangTheme.Warm.ink)
    .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
  }

  private var automaticReviewBinding: Binding<Bool> {
    Binding(
      get: { automaticReviewEnabled },
      set: { enabled in
        if enabled, !hasAIPrivacyConsent {
          message = "请先在写日记的 AI 辅助中阅读并同意 AI 隐私说明。"
          automaticReviewEnabled = false
        } else if enabled, !hasAutomaticReviewPrivacyConsent {
          automaticReviewEnabled = false
          isAutomaticReviewConsentPresented = true
        } else {
          automaticReviewEnabled = enabled
          message = enabled
            ? "已开启：进入应用时会为最近一个完整月份生成一次回顾。"
            : "自动回顾已关闭。"
        }
      }
    )
  }

  private var anniversaryReminderBinding: Binding<Bool> {
    Binding(
      get: { anniversaryRemindersEnabled },
      set: { enabled in
        Task {
          let scheduler = AnniversaryCalendarScheduler()
          if enabled {
            do {
              try await scheduler.enableAndSync(records: viewModel.records)
              anniversaryRemindersEnabled = true
              message = "已写入系统日历，周年当天会提醒你回看。"
            } catch {
              anniversaryRemindersEnabled = false
              message = "日历权限未开启，无法安排周年提醒。"
            }
          } else {
            do {
              try await scheduler.disable()
              anniversaryRemindersEnabled = false
              message = "周年提醒已关闭。"
            } catch {
              anniversaryRemindersEnabled = true
              message = "暂时无法从日历移除周年提醒，请稍后重试。"
            }
          }
        }
      }
    )
  }

  private func settingsToggleSection(
    icon: String,
    title: String,
    description: String,
    isOn: Binding<Bool>,
    accessibilityIdentifier: String
  ) -> some View {
    VStack(alignment: .leading, spacing: ShiguangTheme.Spacing.xxs) {
      HStack(spacing: ShiguangTheme.Spacing.md) {
        Image(systemName: icon)
          .frame(width: 28)
        Text(title)
        Spacer(minLength: ShiguangTheme.Spacing.md)
        Toggle("", isOn: isOn)
          .labelsHidden()
          .accessibilityLabel(title)
          .accessibilityIdentifier(accessibilityIdentifier)
      }
      .foregroundStyle(ShiguangTheme.Warm.ink)
      .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)

      Text(description)
        .font(ShiguangTheme.Typography.caption)
        .foregroundStyle(ShiguangTheme.Warm.secondaryInk)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
  }

  private var exportText: String {
    (try? GrowthRecordExporter.jsonString(records: viewModel.records)) ?? "[]"
  }
}
