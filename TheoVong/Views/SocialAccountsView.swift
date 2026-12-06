import SwiftUI
import UIKit

struct SocialAccountsView: View {
    @EnvironmentObject var store: DataStore
    @Environment(\.openURL) private var openURL
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @State private var selectedPlatform: SocialPlatform? = nil
    @State private var showAddSheet = false
    @State private var editingAccount: SocialAccount? = nil
    @State private var revealedPasswords: Set<UUID> = []
    @State private var copiedToast: String? = nil

    private var filteredAccounts: [SocialAccount] {
        store.socialAccounts.filter { selectedPlatform == nil || $0.platform == selectedPlatform }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 12) {
                    // Platform filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            platformPill(title: "Tất cả", isSelected: selectedPlatform == nil) {
                                selectedPlatform = nil
                            }
                            ForEach(SocialPlatform.allCases, id: \.self) { p in
                                platformPill(title: p.rawValue, isSelected: selectedPlatform == p) {
                                    selectedPlatform = p
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if filteredAccounts.isEmpty {
                        VStack(spacing: 12) {
                            Spacer()
                            Image(systemName: "at.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(AppTheme.accent.opacity(0.75))
                            Text("Chưa có tài khoản MXH nào")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text("Lưu kênh TikTok, Instagram, Facebook, YouTube... Hỗ trợ lưu đăng nhập bằng Email, SĐT hoặc liên kết MXH khác.")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 36)
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(filteredAccounts) { acc in
                                accountCard(acc)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            store.deleteSocialAccount(acc)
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

                if let toast = copiedToast {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(.caption.weight(.bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(AppTheme.accent)
                            .clipShape(Capsule())
                            .padding(.bottom, 90)
                    }
                    .frame(maxWidth: .infinity)
                    .transition(.opacity)
                }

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
            .navigationTitle("Tài khoản MXH")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    TopBarButtons(showSearch: $showSearch, showSettings: $showSettings)
                }
            }
            .sheet(isPresented: $showAddSheet) {
                SocialAccountEditorSheet { newAcc in
                    store.addSocialAccount(newAcc)
                }
            }
            .sheet(item: $editingAccount) { acc in
                SocialAccountEditorSheet(existing: acc) { updated in
                    store.updateSocialAccount(updated)
                }
            }
        }
    }

    private func platformPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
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

    private func accountCard(_ acc: SocialAccount) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.accentMuted)
                        .frame(width: 44, height: 44)
                    Image(systemName: acc.platform.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(acc.displayName)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text("\(acc.platform.rawValue)\(acc.username.isEmpty ? "" : " • \(acc.username)")")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        editingAccount = acc
                    } label: {
                        Image(systemName: "pencil")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .scaleEffect(x: -1, y: 1)
                            .frame(width: 32, height: 32)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    if let url = acc.resolvedURL {
                        Button {
                            openURL(url)
                        } label: {
                            HStack(spacing: 4) {
                                Text("Mở")
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.caption.weight(.bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(AppTheme.accent)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if !acc.loginDisplayValue.isEmpty || !acc.password.isEmpty {
                Divider().background(AppTheme.border)
            }

            if !acc.loginDisplayValue.isEmpty {
                HStack {
                    Text("\(acc.loginDisplayLabel): \(acc.loginDisplayValue)")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    Button {
                        copyText(acc.loginDisplayValue, label: "Đã copy \(acc.loginDisplayLabel.lowercased())")
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.caption)
                            .foregroundColor(AppTheme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !acc.password.isEmpty {
                let isVisible = revealedPasswords.contains(acc.id)
                HStack {
                    Text("Mật khẩu: \(isVisible ? acc.password : String(repeating: "•", count: max(6, acc.password.count)))")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    Button {
                        if isVisible {
                            revealedPasswords.remove(acc.id)
                        } else {
                            revealedPasswords.insert(acc.id)
                        }
                    } label: {
                        Image(systemName: isVisible ? "eye.slash" : "eye")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 8)

                    Button {
                        copyText(acc.password, label: "Đã copy mật khẩu")
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.caption)
                            .foregroundColor(AppTheme.accent)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !acc.note.isEmpty {
                Text(acc.note)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(2)
            }
        }
        .darkCard(padding: 15, cornerRadius: 16)
        .onTapGesture {
            if let url = acc.resolvedURL {
                openURL(url)
            } else {
                editingAccount = acc
            }
        }
    }

    private func copyText(_ text: String, label: String) {
        UIPasteboard.general.string = text
        withAnimation { copiedToast = label }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { copiedToast = nil }
        }
    }
}

struct SocialAccountEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    var existing: SocialAccount?
    var onSave: (SocialAccount) -> Void

    @State private var platform: SocialPlatform = .tiktok
    @State private var displayName: String = ""
    @State private var username: String = ""
    @State private var profileURL: String = ""
    @State private var loginMethod: LoginMethod = .email
    @State private var emailOrPhone: String = ""
    @State private var linkedProvider: LinkedAuthProvider = .google
    @State private var linkedAccountName: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Nền tảng & Liên kết") {
                    Picker("Mạng xã hội", selection: $platform) {
                        ForEach(SocialPlatform.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    TextField("Tên hiển thị / tên kênh...", text: $displayName)
                    TextField("Username (ví dụ: @theovong)", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Link trang cá nhân (https://...)", text: $profileURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Phương thức đăng nhập") {
                    Picker("Đăng nhập bằng", selection: $loginMethod) {
                        ForEach(LoginMethod.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)

                    switch loginMethod {
                    case .email:
                        TextField("Nhập địa chỉ Email...", text: $emailOrPhone)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    case .phone:
                        TextField("Nhập Số điện thoại...", text: $emailOrPhone)
                            .keyboardType(.phonePad)
                    case .socialSSO:
                        Picker("Đăng nhập qua", selection: $linkedProvider) {
                            ForEach(LinkedAuthProvider.allCases, id: \.self) { Text($0.rawValue) }
                        }
                        TextField("Tài khoản liên kết (vd: gmail / tên FB)...", text: $linkedAccountName)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }

                    HStack {
                        if showPassword {
                            TextField(loginMethod == .socialSSO ? "Mật khẩu (tùy chọn)" : "Mật khẩu", text: $password)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        } else {
                            SecureField(loginMethod == .socialSSO ? "Mật khẩu (tùy chọn)" : "Mật khẩu", text: $password)
                        }
                        Button {
                            showPassword.toggle()
                        } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Section("Ghi chú") {
                    TextField("Chủ đề kênh, lịch đăng...", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .navigationTitle(existing == nil ? "Thêm tài khoản MXH" : "Sửa tài khoản")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Hủy") { dismiss() }
                        .foregroundColor(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Lưu") {
                        var acc = existing ?? SocialAccount(displayName: displayName, username: username, profileURL: profileURL)
                        acc.platform = platform
                        acc.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                        acc.username = username.trimmingCharacters(in: .whitespacesAndNewlines)
                        acc.profileURL = profileURL.trimmingCharacters(in: .whitespacesAndNewlines)
                        acc.loginMethod = loginMethod
                        acc.emailOrPhone = emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines)
                        acc.linkedProvider = linkedProvider
                        acc.linkedAccountName = linkedAccountName.trimmingCharacters(in: .whitespacesAndNewlines)
                        acc.password = password
                        acc.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(acc)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.accent)
                    .disabled(displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if let existing = existing {
                    platform = existing.platform
                    displayName = existing.displayName
                    username = existing.username
                    profileURL = existing.profileURL
                    loginMethod = existing.loginMethod
                    emailOrPhone = existing.emailOrPhone
                    linkedProvider = existing.linkedProvider
                    linkedAccountName = existing.linkedAccountName
                    password = existing.password
                    note = existing.note
                }
            }
        }
    }
}
