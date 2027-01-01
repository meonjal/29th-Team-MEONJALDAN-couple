import DesignSystem
import ImageIO
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Load only the selected images. Re-encoding limits memory use and drops photo-library metadata.
private enum RecordImage {
  static func jpeg(_ data: Data) throws -> Data {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: 1280,
    ]
    let output = NSMutableData()
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let resized = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
      let writer = CGImageDestinationCreateWithData(
        output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
    else { throw CocoaError(.fileReadCorruptFile) }
    CGImageDestinationAddImage(
      writer, resized, [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary)
    guard CGImageDestinationFinalize(writer) else { throw CocoaError(.fileWriteUnknown) }
    return output as Data
  }
}

struct RecordPhotosButton<Label: View>: View {
  let limit: Int
  @Binding var loading: Bool
  let append: ([Data]) -> Void
  @ViewBuilder let label: () -> Label
  @State private var selection: [PhotosPickerItem] = []
  @State private var failed = false

  var body: some View {
    PhotosPicker(
      selection: $selection, maxSelectionCount: max(1, limit), selectionBehavior: .ordered,
      matching: .images
    ) {
      if loading { ProgressView() } else { label() }
    }
    .disabled(loading || limit < 1)
    .task(id: selection) {
      guard !selection.isEmpty else { return }
      loading = true
      defer {
        loading = false
        selection = []
      }
      do {
        var result: [Data] = []
        for item in selection.prefix(limit) {
          guard let data = try await item.loadTransferable(type: Data.self) else {
            throw CocoaError(.fileReadCorruptFile)
          }
          let bytes = try await Task.detached(priority: .userInitiated) {
            try RecordImage.jpeg(data)
          }.value
          try Task.checkCancellation()
          result.append(bytes)
        }
        append(result)
      } catch {
        if !Task.isCancelled { failed = true }
      }
    }
    .alert("사진을 불러오지 못했어요. 다시 선택해 주세요.", isPresented: $failed) {
      Button("확인", role: .cancel) {}
    }
  }
}

struct RecordPhoto: View {
  let data: Data

  var body: some View {
    if let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    {
      Image(decorative: image, scale: 1)
        .resizable().scaledToFill()
    } else {
      Image(systemName: "photo")
        .foregroundStyle(Tokens.colorTextSecondary)
    }
  }
}

struct RecordPhotoStrip: View {
  let photos: [Data]
  var remove: ((Int) -> Void)? = nil

  var body: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: Tokens.spacingSm) {
        ForEach(photos.indices, id: \.self) { index in
          Color.clear
            .frame(width: remove == nil ? 210 : 270, height: remove == nil ? 172 : 260)
            .overlay { RecordPhoto(data: photos[index]) }
            .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
            .overlay(alignment: .topTrailing) {
              if let remove {
                Button {
                  remove(index)
                } label: {
                  Image(systemName: "xmark.circle.fill")
                    .font(.system(size: Tokens.fontSizeHeading))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Tokens.colorIconInverse, Tokens.colorBgInverse)
                    .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("사진 \(index + 1) 삭제")
              }
            }
        }
      }
    }
  }
}
