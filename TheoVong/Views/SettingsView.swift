import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var security: SecurityManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var apiKeyInput: String = ""
    @State private var selectedModel: String = AssistantService.shared.selectedModel
    @State private var showPINSetup = false
    @State private var newPIN = ""
    @State private var confirmPIN = ""
    @State private var pinError: String? = nil

    @State private var showExporter = false
    @State private var showImporter = false
    @State private var backupDocument: BackupDocument? = nil
    @State private var statusAlertTitle = ""
    @State private var statusAlertMessage = ""
    @State private var showStatusAlert = false

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Thông tin cá nhân (Đồng bộ 2 chiều với Sai vặt)
                Section {
                    TextField("Tên / Biệt danh", text: $store.userProfile.name)
                    TextField("Tuổi", text: $store.userProfile.age)
                        .keyboardType(.numberPad)
                    TextField("Công việc", text: $store.userProfile.job)
                    TextField("Khu vực sinh sống", text: $store.userProfile.location)

                    Picker("Tình trạng quan hệ", selection: $store.userProfile.relationshipStatus) {
                        ForEach(RelationshipStatusOption.allCases, id: \.rawValue) { opt in
                            Text(opt.rawValue).tag(opt.rawValue)
                        }
                    }

                    if store.userProfile.hasPartner {
                        TextField("Tên / biệt danh người ấy", text: $store.userProfile.partnerName)

                        Toggle("Nhắc ngày kỷ niệm hàng năm", isOn: $store.userProfile.hasAnniversary)
                            .tint(AppTheme.accent)
                        if store.userProfile.hasAnniversary {
                            DatePicker("Ngày kỷ niệm", selection: $store.userProfile.anniversaryDate, displayedComponents: .date)
                        }

                        Toggle("Nhắc sinh nhật người ấy hàng năm", isOn: $store.userProfile.hasPartnerBirthday)
                            .tint(AppTheme.accent)
                        if store.userProfile.hasPartnerBirthday {
                            DatePicker("Sinh nhật người ấy", selection: $store.userProfile.partnerBirthday, displayedComponents: .date)
                        }
                    }

                    TextField("Ghi chú cá nhân để Sai vặt học (sở thích, thói quen, văn phong, slang...)", text: $store.userProfile.styleNote, axis: .vertical)
                        .lineLimit(3...6)

                    Button {
                        store.syncProfileDatesToSchedule()
                        statusAlertTitle = "Đã lưu thông tin cá nhân"
                        statusAlertMessage = store.userProfile.hasPartner && (store.userProfile.hasAnniversary || store.userProfile.hasPartnerBirthday)
                            ? "Đã lưu hồ sơ và tự động thêm lịch nhắc hàng năm (kỷ niệm / sinh nhật) vào mục Lịch!"
                            : "Sai vặt sẽ dùng hồ sơ & ghi chú cá nhân này để hiểu bạn hơn!"
                        showStatusAlert = true
                    } label: {
                        Text("Lưu thông tin cá nhân")
                            .fontWeight(.semibold)
                            .foregroundColor(AppTheme.accent)
                    }
                } header: {
                    Text("Thông tin cá nhân")
                } footer: {
                    Text("Khi chọn Có người yêu / Đã kết hôn, bạn có thể nhập ngày kỷ niệm & sinh nhật để Lịch tự động nhắc hàng năm. Sai vặt cũng tự đọc ghi chú cá nhân để học phong cách của bạn.")
                }

                // MARK: - Bảo mật (Face ID & Mã PIN)
                Section {
                    Toggle("Khóa ứng dụng khi mở", isOn: $security.isLockEnabled)
                        .tint(AppTheme.accent)
                        .onChange(of: security.isLockEnabled) { enabled in
                            if enabled && !security.hasPIN && !security.canUseBiometrics {
                                showPINSetup = true
                            }
                        }

                    if security.isLockEnabled {
                        if security.canUseBiometrics {
                            Toggle("Mở bằng \(security.biometricTypeName)", isOn: $security.useBiometrics)
                                .tint(AppTheme.accent)
                        }

                        Button {
                            newPIN = ""
                            confirmPIN = ""
                            pinError = nil
                            showPINSetup = true
                        } label: {
                            HStack {
                                Label(security.hasPIN ? "Đổi mã PIN (4 số)" : "Đặt mã PIN dự phòng (4 số)", systemImage: "lock.rectangle.on.rectangle")
                                    .foregroundColor(.white)
                                Spacer()
                                Text(security.hasPIN ? "Đã đặt" : "Chưa đặt")
                                    .font(.caption)
                                    .foregroundColor(security.hasPIN ? AppTheme.accent : AppTheme.textSecondary)
                            }
                        }

                        if security.hasPIN {
                            Button(role: .destructive) {
                                security.clearPIN()
                            } label: {
                                Text("Xóa mã PIN")
                            }
                        }
                    }
                } header: {
                    Text("Bảo mật")
                } footer: {
                    Text("Bật khóa để bảo vệ lịch trình, ghi chú và mật khẩu mạng xã hội của bạn bằng \(security.biometricTypeName) hoặc mã PIN.")
                }

                // MARK: - Trợ lý AI (Gemini miễn phí)
                Section {
                    SecureField("Dán Gemini API Key tại đây...", text: $apiKeyInput)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button {
                        security.saveGeminiAPIKey(apiKeyInput)
                        statusAlertTitle = "Đã lưu API Key"
                        statusAlertMessage = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "Đã xóa API Key. Trợ lý sẽ dùng chế độ offline cơ bản."
                            : "Trợ lý AI đã sẵn sàng kết nối Gemini!"
                        showStatusAlert = true
                    } label: {
                        Text("Lưu Gemini API Key")
                            .fontWeight(.semibold)
                            .foregroundColor(AppTheme.accent)
                    }

                    Picker("Model Gemini", selection: $selectedModel) {
                        ForEach(AssistantService.availableModels, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }
                    .onChange(of: selectedModel) { val in
                        AssistantService.shared.selectedModel = val
                    }

                    Button {
                        if let url = URL(string: "https://aistudio.google.com/apikey") {
                            openURL(url)
                        }
                    } label: {
                        Label("Lấy Gemini API Key miễn phí (Google AI Studio)", systemImage: "arrow.up.right.square")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.accent)
                    }
                } header: {
                    Text("Sai vặt (Gemini AI)")
                } footer: {
                    Text("API Key được lưu an toàn trong Keychain trên iPhone của bạn. Nếu không nhập Key, chat vẫn chạy được ở chế độ offline cơ bản.")
                }

                // MARK: - Sao lưu & Khôi phục (Google Drive qua Tệp)
                Section {
                    Button {
                        if let doc = store.makeBackupDocument() {
                            backupDocument = doc
                            showExporter = true
                        }
                    } label: {
                        Label("Sao lưu lên Google Drive / Tệp", systemImage: "icloud.and.arrow.up.fill")
                            .foregroundColor(AppTheme.accent)
                            .fontWeight(.semibold)
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Khôi phục từ Google Drive / Tệp", systemImage: "icloud.and.arrow.down.fill")
                            .foregroundColor(.white)
                    }
                } header: {
                    Text("Sao lưu & Khôi phục dữ liệu")
                } footer: {
                    Text("Cài sẵn app Google Drive trên iPhone và bật Google Drive trong ứng dụng Tệp (Files). Khi bấm Sao lưu, chọn thư mục Google Drive của bạn để đồng bộ an toàn.")
                }

                // MARK: - Thông tin ứng dụng
                Section("Thông tin") {
                    HStack {
                        Text("Ứng dụng")
                        Spacer()
                        Text("Theo Vong 1.0")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    HStack {
                        Text("Tổng mục đang lưu")
                        Spacer()
                        Text("\(store.schedules.count + store.plans.count + store.videoIdeas.count + store.socialAccounts.count) mục")
                            .foregroundColor(AppTheme.accent)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle("Cài đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.accent)
                }
            }
            .onAppear {
                apiKeyInput = security.getGeminiAPIKey()
                selectedModel = AssistantService.shared.selectedModel
            }
            .fileExporter(
                isPresented: $showExporter,
                document: backupDocument,
                contentType: .json,
                defaultFilename: backupFilename()
            ) { result in
                switch result {
                case .success:
                    statusAlertTitle = "Sao lưu thành công"
                    statusAlertMessage = "Toàn bộ lịch trình, kế hoạch, ý tưởng video và tài khoản MXH đã được xuất ra file sao lưu."
                case .failure(let error):
                    statusAlertTitle = "Chưa sao lưu được"
                    statusAlertMessage = error.localizedDescription
                }
                showStatusAlert = true
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json]
            ) { result in
                switch result {
                case .success(let url):
                    do {
                        let count = try store.restore(from: url)
                        statusAlertTitle = "Khôi phục thành công"
                        statusAlertMessage = "Đã khôi phục \(count) mục dữ liệu từ file sao lưu."
                    } catch {
                        statusAlertTitle = "File không hợp lệ"
                        statusAlertMessage = "Không thể đọc file sao lưu này (\(error.localizedDescription))."
                    }
                case .failure(let error):
                    statusAlertTitle = "Lỗi chọn file"
                    statusAlertMessage = error.localizedDescription
                }
                showStatusAlert = true
            }
            .sheet(isPresented: $showPINSetup) {
                NavigationStack {
                    Form {
                        Section("Đặt mã PIN 4 chữ số") {
                            SecureField("Nhập 4 số PIN", text: $newPIN)
                                .keyboardType(.numberPad)
                            SecureField("Nhập lại 4 số PIN", text: $confirmPIN)
                                .keyboardType(.numberPad)
                        }
                        if let pinError = pinError {
                            Text(pinError)
                                .font(.footnote)
                                .foregroundColor(AppTheme.danger)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .background(AppTheme.background)
                    .navigationTitle("Mã PIN mở khóa")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Hủy") { showPINSetup = false }
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Lưu") {
                                guard newPIN.count == 4, newPIN.allSatisfy({ $0.isNumber }) else {
                                    pinError = "Mã PIN phải gồm đúng 4 chữ số."
                                    return
                                }
                                guard newPIN == confirmPIN else {
                                    pinError = "Hai lần nhập mã PIN không khớp."
                                    return
                                }
                                security.savePIN(newPIN)
                                security.isLockEnabled = true
                                showPINSetup = false
                            }
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.accent)
                        }
                    }
                }
            }
            .alert(statusAlertTitle, isPresented: $showStatusAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(statusAlertMessage)
            }
        }
    }

    private func backupFilename() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return "TheoVong_Backup_\(fmt.string(from: Date()))"
    }
}
