import SwiftUI
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct VideoIdeasView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.openURL) private var openURL
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @State private var selectedStatus: VideoStatus? = nil
    @State private var showAddSheet = false
    @State private var editingIdea: VideoIdea? = nil
    @State private var previewAttachment: MediaAttachment? = nil

    private var filteredIdeas: [VideoIdea] {
        store.videoIdeas.filter { selectedStatus == nil || $0.status == selectedStatus }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    // Status pipeline filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            statusPill(title: "Tất cả", isSelected: selectedStatus == nil) {
                                selectedStatus = nil
                            }
                            ForEach(VideoStatus.allCases, id: \.self) { status in
                                statusPill(title: status.rawValue, isSelected: selectedStatus == status) {
                                    selectedStatus = status
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if filteredIdeas.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "play.square.stack.fill")
                                .font(.system(size: 40))
                                .foregroundColor(AppTheme.accent.opacity(0.75))
                            Text("Chưa có ý tưởng video nào")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Ghi lại ý tưởng, câu hook, kịch bản và đính kèm ảnh/video mẫu từ máy.")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 36)
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(filteredIdeas) { idea in
                                ideaCard(idea)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.deleteVideoIdea(idea)
                                        } label: {
                                            Label("Xóa", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                }
                .padding(.top, 8)

                Button {
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.black)
                        .frame(width: 56, height: 56)
                        .background(AppTheme.accent)
                        .clipShape(Circle())
                        .shadow(color: AppTheme.accent.opacity(0.35), radius: 10, y: 4)
                }
                .padding(20)
            }
            .navigationTitle("Media")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    TopBarButtons(showSearch: $showSearch, showSettings: $showSettings)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                VideoIdeaEditorSheet { newIdea in
                    store.addVideoIdea(newIdea)
                }
            }
            .sheet(item: $editingIdea) { idea in
                VideoIdeaEditorSheet(existing: idea) { updated in
                    store.updateVideoIdea(updated)
                }
            }
            .sheet(item: $previewAttachment) { att in
                MediaPreviewSheet(attachment: att)
            }
        }
    }

    private func statusPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(isSelected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AppTheme.accent : AppTheme.surface)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.clear : AppTheme.border, lineWidth: 1))
        }
    }

    private func ideaCard(_ idea: VideoIdea) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(idea.platform.rawValue, systemImage: idea.platform.icon)
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.surfaceElevated)
                    .clipShape(Capsule())

                Label(idea.status.rawValue, systemImage: idea.status.icon)
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.accentMuted)
                    .clipShape(Capsule())

                Spacer()

                Button {
                    editingIdea = idea
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .scaleEffect(x: -1, y: 1)
                        .frame(width: 30, height: 30)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Text(idea.title)
                .font(.headline)
                .foregroundColor(.white)

            if !idea.hook.isEmpty {
                Text("Hook: \(idea.hook)")
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(AppTheme.accent)
                    .lineLimit(2)
            }

            if !idea.script.isEmpty {
                Text(idea.script)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(3)
            }

            // Attached Photos & Videos thumbnail strip
            if !idea.attachments.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(idea.attachments) { att in
                            Button {
                                previewAttachment = att
                            } label: {
                                AttachmentThumbnailView(attachment: att, size: 74)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 2)
                }
            }

            if let refURL = resolvedReferenceURL(idea.referenceURL) {
                Button {
                    openURL(refURL)
                } label: {
                    Label("Mở link tham khảo", systemImage: "arrow.up.right.square")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.accent)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .darkCard(padding: 15, cornerRadius: 16)
        .onTapGesture {
            editingIdea = idea
        }
    }

    private func resolvedReferenceURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://" + trimmed)
    }
}

struct AttachmentThumbnailView: View {
    let attachment: MediaAttachment
    var size: CGFloat = 74

    var body: some View {
        ZStack {
            if let img = MediaStorageManager.shared.loadThumbnail(for: attachment) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipped()
            } else {
                Rectangle()
                    .fill(AppTheme.surfaceElevated)
                    .frame(width: size, height: size)
                Image(systemName: attachment.isVideo ? "video.fill" : "photo")
                    .foregroundColor(AppTheme.accent)
            }

            if attachment.isVideo {
                Image(systemName: "play.circle.fill")
                    .font(.title3)
                    .foregroundColor(.white)
                    .shadow(radius: 4)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

struct MediaPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    let attachment: MediaAttachment

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                let fileURL = MediaStorageManager.shared.url(for: attachment.filename)
                if attachment.isVideo {
                    VideoPlayer(player: AVPlayer(url: fileURL))
                        .ignoresSafeArea(edges: .bottom)
                } else if let img = UIImage(contentsOfFile: fileURL.path) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                } else {
                    Text("Không thể mở tệp này")
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .navigationTitle(attachment.isVideo ? "Video đính kèm" : "Ảnh đính kèm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
    }
}

struct VideoIdeaEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    var existing: VideoIdea?
    var onSave: (VideoIdea) -> Void

    @State private var title: String = ""
    @State private var hook: String = ""
    @State private var script: String = ""
    @State private var platform: SocialPlatform = .tiktok
    @State private var status: VideoStatus = .idea
    @State private var referenceURL: String = ""
    @State private var attachments: [MediaAttachment] = []
    @State private var selectedPickerItems: [PhotosPickerItem] = []
    @State private var isImportingMedia: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Thông tin video") {
                    TextField("Tiêu đề ý tưởng...", text: $title)
                    Picker("Nền tảng", selection: $platform) {
                        ForEach(SocialPlatform.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    Picker("Trạng thái", selection: $status) {
                        ForEach(VideoStatus.allCases, id: \.self) { Text($0.rawValue) }
                    }
                }

                Section("Ảnh & Video từ máy") {
                    PhotosPicker(
                        selection: $selectedPickerItems,
                        maxSelectionCount: 5,
                        matching: .any(of: [.images, .videos])
                    ) {
                        HStack {
                            Label("Tải ảnh / video từ thư viện", systemImage: "photo.on.rectangle.angled")
                                .foregroundColor(AppTheme.accent)
                                .fontWeight(.semibold)
                            Spacer()
                            if isImportingMedia {
                                ProgressView().tint(AppTheme.accent)
                            }
                        }
                    }

                    if !attachments.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(attachments) { att in
                                    ZStack(alignment: .topTrailing) {
                                        AttachmentThumbnailView(attachment: att, size: 80)
                                        Button {
                                            MediaStorageManager.shared.deleteAttachment(att)
                                            attachments.removeAll { $0.id == att.id }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.white)
                                                .background(Color.black.clipShape(Circle()))
                                        }
                                        .buttonStyle(.plain)
                                        .offset(x: 4, y: -4)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }

                Section("Hook & Kịch bản") {
                    TextField("Câu Hook mở đầu (3 giây đầu)...", text: $hook, axis: .vertical)
                        .lineLimit(2...3)
                    TextField("Kịch bản / các ý chính...", text: $script, axis: .vertical)
                        .lineLimit(4...10)
                }

                Section("Link tham khảo") {
                    TextField("https://...", text: $referenceURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle(existing == nil ? "Thêm ý tưởng" : "Sửa ý tưởng")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") {
                        var idea = existing ?? VideoIdea(title: title)
                        idea.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        idea.hook = hook.trimmingCharacters(in: .whitespacesAndNewlines)
                        idea.script = script.trimmingCharacters(in: .whitespacesAndNewlines)
                        idea.platform = platform
                        idea.status = status
                        idea.referenceURL = referenceURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        idea.attachments = attachments
                        onSave(idea)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.accent)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isImportingMedia)
                }
            }
            .onAppear {
                if let existing = existing {
                    title = existing.title
                    hook = existing.hook
                    script = existing.script
                    platform = existing.platform
                    status = existing.status
                    referenceURL = existing.referenceURL
                    attachments = existing.attachments
                }
            }
            .onChange(of: selectedPickerItems) { newItems in
                guard !newItems.isEmpty else { return }
                isImportingMedia = true
                Task {
                    for item in newItems {
                        let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) || $0.conforms(to: .video) }
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            let saved: MediaAttachment?
                            if isVideo {
                                saved = MediaStorageManager.shared.saveVideoData(data, fileExtension: "mov")
                            } else {
                                saved = MediaStorageManager.shared.saveImageData(data)
                            }
                            if let saved = saved {
                                await MainActor.run {
                                    attachments.append(saved)
                                }
                            }
                        }
                    }
                    await MainActor.run {
                        selectedPickerItems = []
                        isImportingMedia = false
                    }
                }
            }
        }
    }
}
