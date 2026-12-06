# Theo Vong — Ứng dụng Cá Nhân Cho iPhone (iOS)

Ứng dụng cá nhân phong cách tối giản (nền đen AMOLED + nút xanh lá Spotify), hoạt động hoàn toàn miễn phí không cần App Store và không cần máy Mac.

## Tính năng chính
- **Lịch trình cá nhân:** Chọn ngày theo tuần, đặt nhắc nhở tự động (thông báo iPhone).
- **Kế hoạch & Ghi chú (Plans / To-Do):** Danh sách checklist có thanh tiến độ `%` màu xanh lá, ghim ghi chú quan trọng.
- **Ý tưởng Video:** Lưu tiêu đề, câu Hook mở đầu, kịch bản, phân loại nền tảng (TikTok, Instagram, YouTube...) và trạng thái (`Ý tưởng` → `Đang viết` → `Đã quay` → `Đã đăng`).
- **Tài khoản MXH:** Lưu danh sách tài khoản, bấm **Mở** để nhảy thẳng sang app/link mạng xã hội tương ứng, copy 1 chạm, ẩn/hiện mật khẩu.
- **Thanh tìm kiếm chung:** Tìm xuyên suốt cả 4 mục chỉ bằng 1 ô tìm kiếm.
- **Trợ lý Chat AI:** Nhắn tự nhiên bằng tiếng Việt để tự động tạo Lịch trình, Kế hoạch, Ý tưởng Video, Tài khoản MXH (dùng **Gemini API miễn phí** + chế độ **dự phòng offline**).
- **Bảo mật:** Bật/tắt khóa ứng dụng bằng **Face ID / Touch ID** hoặc **mã PIN 4 số**.
- **Sao lưu & Khôi phục Google Drive:** Xuất/nhập file `.json` trực tiếp qua ứng dụng Tệp (Files) liên kết với Google Drive.

---

## Hướng dẫn từng bước cho người mới (Không cần biết lập trình)

### Bước 1: Tạo tài khoản GitHub (Miễn phí — 1 phút)
1. Vào [https://github.com](https://github.com) → bấm **Sign up** và tạo tài khoản bằng email của bạn.
2. Sau khi đăng nhập, bấm dấu **`+`** ở góc trên phải → chọn **New repository**.
3. Đặt tên là `TheoVong`, chọn chế độ **Public** (để được build máy Mac ảo miễn phí không giới hạn), rồi bấm **Create repository**.

### Bước 2: Đưa thư mục code này lên GitHub
- **Cách dễ nhất (không cần gõ lệnh):** Cài [GitHub Desktop](https://desktop.github.com/) trên Windows → đăng nhập → chọn **Add Local Repository** trỏ vào thư mục `TheoVong` này → bấm **Publish repository**.
- *(Hoặc báo mình biết sau khi bạn tạo xong tài khoản GitHub, mình sẽ hướng dẫn đẩy lên chỉ trong 2 bước).*

### Bước 3: Tải file `TheoVong.ipa` về máy Windows
1. Mở trang repository `TheoVong` của bạn trên GitHub.
2. Bấm vào tab **Actions** ở thanh menu trên cùng.
3. Chọn workflow **Build Theo Vong iOS (.ipa)** (nếu chưa tự chạy thì bấm nút **Run workflow**).
4. Đợi khoảng **2–4 phút** đến khi hiện dấu tích xanh lá (✅).
5. Bấm vào bản chạy đó → kéo xuống phần **Artifacts** → bấm tải **TheoVong-iOS-IPA** rồi giải nén sẽ thấy file `TheoVong.ipa`.

### Bước 4: Cài `TheoVong.ipa` lên iPhone từ Windows (Miễn phí)
Bạn chọn 1 trong 2 phần mềm miễn phí trên Windows:
- **Sideloadly (nhanh nhất):**
  1. Tải [Sideloadly](https://sideloadly.io/) và cài iTunes + iCloud bản tải trực tiếp từ trang chủ Apple (không phải bản Microsoft Store).
  2. Cắm cáp iPhone vào máy tính Windows, chọn **Tin cậy máy tính này** trên iPhone.
  3. Mở Sideloadly → kéo thả file `TheoVong.ipa` vào → nhập Apple ID của bạn → bấm **Start**.
- **AltStore (khuyên dùng lâu dài vì tự gia hạn mỗi 7 ngày qua Wi-Fi):**
  1. Tải [AltServer cho Windows](https://altstore.io/) → cài AltStore lên iPhone.
  2. Gửi file `TheoVong.ipa` sang iPhone → mở bằng AltStore để cài.

> **Lưu ý trên iPhone sau khi cài xong lần đầu:**
> - Vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → chạm vào Apple ID của bạn → bấm **Tin cậy**.
> - Nếu iOS yêu cầu: Vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển (Developer Mode)** → bật lên và khởi động lại máy.

### Bước 5: Kích hoạt Trợ lý AI & Sao lưu Google Drive trong app
1. **Lấy Gemini API Key miễn phí:** Mở app **Theo Vong** → bấm biểu tượng **Cài đặt (⚙️)** → bấm **Lấy Gemini API Key miễn phí** (vào Google AI Studio, đăng nhập Gmail, bấm *Create API key*) → copy dán vào app và bấm **Lưu**.
2. **Sao lưu lên Google Drive:** Cài sẵn app **Google Drive** trên iPhone → mở app **Tệp (Files)** của iPhone → bấm dấu `...` → **Sửa** → bật **Google Drive**. Từ đó, mỗi khi bấm **Sao lưu lên Google Drive** trong Theo Vong, bạn chỉ cần chọn thư mục Drive và bấm Lưu!
