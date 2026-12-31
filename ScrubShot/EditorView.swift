import SwiftUI

struct EditorView: View {
    // The editor keeps its own copy, so "Start again" can clear the screenshot while this view is still closing.
    @State private var shot: Shot
    @State private var copied = false

    init(shot: Shot) {
        _shot = State(initialValue: shot)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(shot.hiddenCount == 1 ? "1 detail hidden" : "\(shot.hiddenCount) details hidden")
                    .font(.title2.bold())
                    .contentTransition(.numericText())
                Text("Tap a black box to show it again. Tap any word to hide it. Check the whole image before you share it, because some details can be missed.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                picture
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) { actions }
        .sensoryFeedback(.selection, trigger: shot.hiddenCount)
    }

    private var picture: some View {
        Image(uiImage: shot.image)
            .resizable()
            .scaledToFit()
            .overlay {
                GeometryReader { space in
                    ForEach(shot.regions) { region in
                        Rectangle()
                            .fill(region.isHidden ? Color.black : Color.white.opacity(0.001))
                            .frame(width: region.frame.width * space.size.width,
                                   height: region.frame.height * space.size.height)
                            .position(x: region.frame.midX * space.size.width,
                                      y: region.frame.midY * space.size.height)
                            .onTapGesture {
                                withAnimation(.snappy) { shot.toggle(region) }
                            }
                            .accessibilityLabel(region.isHidden ? "Hidden \(region.kind?.label ?? "text")" : region.text)
                            .accessibilityHint(region.isHidden ? "Shows this again" : "Hides this")
                            .accessibilityAddTraits(.isButton)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var actions: some View {
        HStack(spacing: 12) {
            Button {
                UIPasteboard.general.string = shot.safeText
                copied = true
            } label: {
                Text(copied ? "Copied" : "Copy text").frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            ShareLink(item: SafeImage(shot: shot),
                      preview: SharePreview("Screenshot with details hidden", image: SafeImage(shot: shot))) {
                Text("Share image").frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
        }
        .font(.headline)
        .padding()
        .background(.bar)
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}
