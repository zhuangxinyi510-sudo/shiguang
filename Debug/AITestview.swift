import SwiftUI


struct AITestView: View {

    @State private var input = ""
    @State private var result = ""

    @State private var isLoading = false


    var body: some View {

        VStack(spacing: 20) {

            Text("AI API 测试")
                .font(.title)


            TextField(
                "输入一句话",
                text: $input
            )
            .textFieldStyle(.roundedBorder)


            Button {

                sendMessage()

            } label: {

                if isLoading {

                    ProgressView()

                } else {

                    Text("发送给 AI")
                }
            }
            .disabled(
                isLoading || input.isEmpty
            )


            Text(result)
                .frame(
                    maxWidth: .infinity,
                    alignment: .leading
                )


            Spacer()
        }
        .padding()
    }


    private func sendMessage() {

        Task {

            isLoading = true

            defer {
                isLoading = false
            }


            do {

                result = try await AIService.shared
                    .sendMessage(input)

            } catch {

                result = "请求失败：\(error)"
            }
        }
    }
}//
//  AITestview.swift
//  Shiguang
//
//  Created by 庄 on 2026/8/12.
//

