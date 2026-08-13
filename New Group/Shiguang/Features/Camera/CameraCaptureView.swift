import AVFoundation
import SwiftUI
import UIKit

struct CameraCaptureView: View {
  @ObservedObject var viewModel: TimelineViewModel

  @Environment(\.dismiss) private var dismiss
  @State private var message: String?
  @State private var isSaving = false
  @State private var permissionState: CameraPermissionState = .checking
  private let mediaStorage = RecordMediaStorage()

  var body: some View {
    Group {
      if ProcessInfo.processInfo.arguments.contains("-camera-fixture") {
        cameraFixture
      } else if permissionState == .authorized,
                UIImagePickerController.isSourceTypeAvailable(.camera) {
        SystemCameraPicker(
          onCapture: save,
          onCancel: { dismiss() }
        )
        .ignoresSafeArea()
      } else if permissionState == .denied {
        cameraPermissionDenied
      } else if permissionState == .checking {
        ProgressView("正在检查相机权限…")
          .tint(ShiguangTheme.Warm.ink)
      } else {
        unavailableCamera
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("camera.capture.view")
    .overlay(alignment: .top) {
      if let message {
        Text(message)
          .font(ShiguangTheme.Typography.callout)
          .foregroundStyle(.white)
          .padding(.horizontal, ShiguangTheme.Spacing.md)
          .padding(.vertical, ShiguangTheme.Spacing.sm)
          .background(.black.opacity(0.72))
          .clipShape(Capsule())
          .padding(.top, ShiguangTheme.Spacing.lg)
      }
    }
    .task { await requestCameraAccessIfNeeded() }
  }

  private var cameraFixture: some View {
    ZStack {
      Color.black.ignoresSafeArea()

      VStack {
        HStack {
          Button("取消") { dismiss() }
            .foregroundStyle(.white)
          Spacer()
        }
        Spacer()
        Image(systemName: "camera.viewfinder")
          .font(.system(size: 72, weight: .thin))
          .foregroundStyle(.white.opacity(0.7))
        Spacer()
        Button {
          saveFixturePhoto()
        } label: {
          Circle()
            .fill(.white)
            .frame(width: 72, height: 72)
            .overlay {
              Circle().stroke(.black.opacity(0.25), lineWidth: 2)
                .padding(5)
            }
        }
        .accessibilityLabel("拍照")
        .accessibilityIdentifier("camera.capture.shutter")
        .padding(.bottom, 34)
      }
      .padding(.horizontal, ShiguangTheme.Spacing.page)
    }
  }

  private var unavailableCamera: some View {
    NavigationStack {
      ContentUnavailableView(
        "相机不可用",
        systemImage: "camera.fill",
        description: Text("当前设备没有可用相机。")
      )
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("取消") { dismiss() }
        }
      }
    }
  }

  private var cameraPermissionDenied: some View {
    NavigationStack {
      ContentUnavailableView {
        Label("需要相机权限", systemImage: "camera.fill")
      } description: {
        Text("请在系统设置中允许拾光星球访问相机，才能拍摄成长照片。")
      } actions: {
        Button("前往设置") {
          guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
          UIApplication.shared.open(url)
        }
        .buttonStyle(.borderedProminent)
      }
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("取消") { dismiss() }
        }
      }
    }
  }

  private func requestCameraAccessIfNeeded() async {
    guard !ProcessInfo.processInfo.arguments.contains("-camera-fixture") else {
      permissionState = .authorized
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      permissionState = .authorized
    case .notDetermined:
      permissionState = await AVCaptureDevice.requestAccess(for: .video)
        ? .authorized
        : .denied
    case .denied, .restricted:
      permissionState = .denied
    @unknown default:
      permissionState = .denied
    }
  }

  private func saveFixturePhoto() {
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8))
    let image = renderer.image { context in
      UIColor.systemYellow.setFill()
      context.cgContext.fill(CGRect(origin: .zero, size: CGSize(width: 8, height: 8)))
    }
    save(image)
  }

  private func save(_ image: UIImage) {
    guard !isSaving, let data = image.jpegData(compressionQuality: 0.9) else {
      message = "照片读取失败，请重试。"
      return
    }
    isSaving = true
    Task {
      do {
        let url = try mediaStorage.store(data: data, fileExtension: "jpg")
        let didSave = await viewModel.addMedia(
          items: [StoredRecordMedia(url: url, kind: .image)],
          source: "我"
        )
        if didSave {
          dismiss()
        } else {
          mediaStorage.remove(urls: [url])
          message = "保存失败，请重试。"
        }
      } catch {
        message = "照片保存失败，请重试。"
      }
      isSaving = false
    }
  }
}

private enum CameraPermissionState {
  case checking
  case authorized
  case denied
}

private struct SystemCameraPicker: UIViewControllerRepresentable {
  let onCapture: (UIImage) -> Void
  let onCancel: () -> Void

  func makeCoordinator() -> Coordinator {
    Coordinator(onCapture: onCapture, onCancel: onCancel)
  }

  func makeUIViewController(context: Context) -> UIImagePickerController {
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    picker.cameraCaptureMode = .photo
    picker.delegate = context.coordinator
    return picker
  }

  func updateUIViewController(
    _ uiViewController: UIImagePickerController,
    context: Context
  ) {}

  final class Coordinator: NSObject, UIImagePickerControllerDelegate,
    UINavigationControllerDelegate {
    private let onCapture: (UIImage) -> Void
    private let onCancel: () -> Void

    init(onCapture: @escaping (UIImage) -> Void, onCancel: @escaping () -> Void) {
      self.onCapture = onCapture
      self.onCancel = onCancel
    }

    func imagePickerController(
      _ picker: UIImagePickerController,
      didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
      guard let image = info[.originalImage] as? UIImage else {
        onCancel()
        return
      }
      onCapture(image)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
      onCancel()
    }
  }
}
