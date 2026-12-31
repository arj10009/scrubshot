import PhotosUI
import SwiftUI

struct HomeView: View {
    @State private var shot: Shot?
    @State private var photo: PhotosPickerItem?
    @State private var isReading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if let shot {
                    EditorView(shot: shot)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Start again") { self.shot = nil }
                            }
                        }
                } else {
                    start
                }
            }
            .navigationTitle(shot == nil ? "" : "ScrubShot")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: photo) { _, picked in
                guard let picked else { return }
                photo = nil
                read {
                    guard let data = try await picked.loadTransferable(type: Data.self),
                          let image = UIImage(data: data) else { throw Shot.ReadError.unreadable }
                    return image
                }
            }
        }
    }

    private var start: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("ScrubShot")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Hide names, numbers and addresses in a screenshot before you share it.")
                .font(.title2.weight(.semibold))
            Text("Everything happens on this phone. Your screenshot is never uploaded or saved.")
                .foregroundStyle(.secondary)
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
            }
            Spacer()
            if isReading {
                ProgressView("Looking for personal details\u{2026}").frame(maxWidth: .infinity)
            } else {
                PhotosPicker(selection: $photo, matching: .images) {
                    Text("Choose a screenshot")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                Button("Try it with a made-up message") { read { Sample.screenshot() } }
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }

    private func read(_ load: @escaping () async throws -> UIImage) {
        isReading = true
        errorMessage = nil
        Task {
            defer { isReading = false }
            do {
                shot = try await Shot.read(load())
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
