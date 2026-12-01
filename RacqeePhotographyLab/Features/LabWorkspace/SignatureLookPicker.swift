import SwiftUI

struct SignatureLookPicker: View {
    let selection: SignatureLook
    let thumbnails: [SignatureLook: CGImage]
    let select: (SignatureLook) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(SignatureLook.allCases, id: \.self) { look in
                    Button {
                        select(look)
                    } label: {
                        VStack(spacing: 5) {
                            thumbnail(for: look)
                            Text(look.title)
                                .font(selection == look ? .caption.weight(.semibold) : .caption)
                                .fixedSize()
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == look ? .isSelected : [])
                    .accessibilityHint(look == .original ? "Bypasses the Signature Look" : "")
                }
            }
            .padding(.vertical, 3)
            .padding(.horizontal, 2)
        }
        .scrollIndicators(.hidden)
        .accessibilityLabel("Select a Signature Look")
    }

    private func thumbnail(for look: SignatureLook) -> some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(.quaternary)
            .frame(width: 64, height: 64)
            .overlay {
                if let image = thumbnails[look] {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay {
                if selection == look {
                    RoundedRectangle(cornerRadius: 7)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                }
            }
            .accessibilityHidden(true)
    }
}
