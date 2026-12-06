import SwiftUI

struct LockScreenView: View {
    @EnvironmentObject var security: SecurityManager
    @State private var enteredPIN: String = ""

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.accentMuted)
                            .frame(width: 72, height: 72)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(AppTheme.accent)
                    }

                    Text("Theo Vong")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.white)

                    Text(security.hasPIN ? "Nhập mã PIN hoặc dùng \(security.biometricTypeName)" : "Xác thực bằng \(security.biometricTypeName)")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                }

                if security.hasPIN {
                    // PIN dots
                    HStack(spacing: 18) {
                        ForEach(0..<4, id: \.self) { index in
                            Circle()
                                .fill(index < enteredPIN.count ? AppTheme.accent : AppTheme.surfaceElevated)
                                .frame(width: 14, height: 14)
                                .overlay(
                                    Circle().stroke(AppTheme.border, lineWidth: 1)
                                )
                        }
                    }
                    .padding(.vertical, 8)
                }

                if let error = security.authError {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(AppTheme.danger)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                if security.hasPIN {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(1...9, id: \.self) { num in
                            pinButton("\(num)")
                        }

                        if security.useBiometrics && security.canUseBiometrics {
                            Button {
                                security.authenticateWithBiometrics()
                            } label: {
                                Image(systemName: security.biometricTypeName == "Face ID" ? "faceid" : "touchid")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(AppTheme.accent)
                                    .frame(width: 72, height: 72)
                                    .background(AppTheme.surface)
                                    .clipShape(Circle())
                            }
                        } else {
                            Color.clear.frame(width: 72, height: 72)
                        }

                        pinButton("0")

                        Button {
                            if !enteredPIN.isEmpty {
                                enteredPIN.removeLast()
                            }
                        } label: {
                            Image(systemName: "delete.left.fill")
                                .font(.system(size: 20))
                                .foregroundColor(AppTheme.textSecondary)
                                .frame(width: 72, height: 72)
                                .background(AppTheme.surface)
                                .clipShape(Circle())
                        }
                    }
                    .padding(.horizontal, 42)
                } else {
                    Button {
                        security.authenticateWithBiometrics()
                    } label: {
                        Label("Mở khóa bằng \(security.biometricTypeName)", systemImage: "faceid")
                    }
                    .buttonStyle(GreenPrimaryButtonStyle())
                    .padding(.horizontal, 40)
                }

                Spacer()
            }
        }
        .onAppear {
            if security.useBiometrics && security.canUseBiometrics {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    security.authenticateWithBiometrics()
                }
            }
        }
    }

    private func pinButton(_ digit: String) -> some View {
        Button {
            guard enteredPIN.count < 4 else { return }
            enteredPIN.append(digit)
            if enteredPIN.count == 4 {
                let ok = security.verifyPIN(enteredPIN)
                if !ok {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        enteredPIN = ""
                    }
                }
            }
        } label: {
            Text(digit)
                .font(.system(size: 26, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(AppTheme.surface)
                .clipShape(Circle())
                .overlay(Circle().stroke(AppTheme.border, lineWidth: 1))
        }
    }
}
