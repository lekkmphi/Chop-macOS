# Phát triển và đóng gói Chớp

## Môi trường

Dùng Mac Apple Silicon với macOS 14 trở lên, Xcode Command Line Tools và một phiên đăng nhập có giao diện. Dự án gọi trực tiếp Swift compiler và các framework hệ thống. Không có bước tải thư viện Swift Package Manager.

```sh
xcode-select -p
swift --version
git clone https://github.com/lekkmphi/Chop-macOS.git
cd Chop-macOS
bash build.sh
```

Tệp đầu ra là **Chop.app** tại thư mục gốc. Nếu cần tạo lại biểu tượng, chạy `swift Tools/Icon.swift` trước khi build. Không chạy hai bản có cùng bundle ID khi thử phím tắt. Xem [hướng dẫn biên dịch Windows](../Windows/README.md#biên-dịch-và-kiểm-tra) để tạo bản x64.

## Bản đồ mã nguồn

| Tệp | Trách nhiệm |
| --- | --- |
| [main.swift](../Sources/main.swift) | Vòng đời app, thanh menu, lớp chọn vùng, tác vụ chụp và lịch lấy mẫu cuộn |
| [About.swift](../Sources/About.swift) | Cửa sổ giới thiệu và thông tin phiên bản lấy từ gói ứng dụng |
| [Editor.swift](../Sources/Editor.swift) | Cửa sổ chỉnh sửa, hoàn tác, bộ nhớ tạm, xuất tệp và ghim |
| [Studio.swift](../Sources/Studio.swift) | Thanh công cụ, màu, độ dày, kiểu nét, điều khiển thu phóng và xuất tệp |
| [Annotation.swift](../Sources/Annotation.swift) | Ảnh nền, tham số vẽ, dữ liệu chú thích và kết xuất |
| [Canvas.swift](../Sources/Canvas.swift) | Sự kiện chuột, phím công cụ và vẽ chú thích |
| [Image.swift](../Sources/Image.swift) | Bitmap, ghép ảnh, tính độ dịch dọc, nền và nhận dạng bằng Vision |
| [Shortcuts.swift](../Sources/Shortcuts.swift) | Ghi tổ hợp phím, kiểm tra trùng, đăng ký Carbon và lưu cấu hình |
| [Language.swift](../Sources/Language.swift) | Chuỗi Anh–Việt và cập nhật giao diện cửa sổ đang mở |
| [Login.swift](../Sources/Login.swift) | Đăng ký đăng nhập bằng SMAppService và đồng bộ trạng thái |
| [Info.plist](../Info.plist) | Định danh, phiên bản, hệ điều hành tối thiểu và loại tệp |

## Luồng xử lý

1. Lệnh từ bảng điều khiển hoặc phím toàn hệ thống gọi `Controller.go`. Ứng dụng kiểm tra quyền, chọn vùng nếu cần rồi gọi công cụ screencapture của macOS.
2. PNG tạm được đọc thành bitmap. Lệnh OCR chuyển ảnh cho Vision. Lệnh thông thường mở Editor. Chụp cuộn giữ ảnh trước và kết quả đã ghép.
3. Bộ hẹn giờ thử lấy mẫu mỗi 0,55 giây và bỏ qua lượt khi đang bận. Hàm `displacement` so sánh các hàng mẫu, tìm độ dịch dọc và bỏ phần trùng ở ảnh mới. Lượt thứ 180 kết thúc phiên. Nền đồng nhất hoặc hoạ tiết lặp có thể làm kết quả sai.
4. Artwork giữ ảnh nền và các chú thích riêng. Canvas dựng bản xem trước. Editor lưu trạng thái để hoàn tác, chỉ tính mỗi bitmap dùng chung một lần. Lịch sử giữ tối đa 30 trạng thái trước, thu gọn khi tổng vượt 75 triệu pixel và giữ ít nhất một trạng thái nếu có.
5. Giới hạn 60 triệu pixel áp dụng cho nhiều thao tác đọc, ghép và đổi kích thước. Một bitmap RGBA 60 triệu pixel cần khoảng 240 MB, chưa tính các bản sao và lịch sử.

## Kiểm thử

```sh
bash test.sh
```

Script biên dịch với cờ TESTING và chạy [Checks.swift](../Tests/Checks.swift). [StudioChecks.swift](../Tests/StudioChecks.swift) kiểm tra kéo, chọn, thay đổi kích thước, cắt, sao chép và xuất ảnh. Kết quả thành công có dòng PASS. Bộ thử dùng ảnh tổng hợp, một clipboard riêng cho thử sao chép và tạo ảnh cửa sổ trong thư mục tạm. Bộ thử có thể mở cửa sổ và đăng ký phím tạm thời. Tránh chạy cùng ứng dụng đang dùng các tổ hợp thử.

| Kiểm tra thủ công trước khi phát hành | Kết quả mong đợi |
| --- | --- |
| Chụp vùng trên màn hình phụ, thử Esc | Đúng vùng đã chọn, Esc không mở ảnh |
| Chụp khi chưa cấp quyền, sau đó cấp và mở lại | Hướng dẫn quyền rõ ràng và chụp được sau khi cho phép |
| Cuộn trang có thanh cố định | Kiểm tra đường ghép và thao tác dừng ở cả hai chế độ |
| Đổi ngôn ngữ trong lúc vẽ | Ảnh vẫn còn, nhãn và menu đổi ngôn ngữ |
| Lưu PNG, JPEG và PDF | Mở lại bằng Preview, đối chiếu kích thước và chú thích |
| Bật rồi tắt đăng nhập | Đối chiếu mục đăng nhập sau từng thay đổi và thử đăng nhập lại |

## Tạo bản phát hành

1. Cập nhật CFBundleVersion và CFBundleShortVersionString trong Info.plist. Đối chiếu tên gói trong tài liệu và cập nhật [CHANGELOG](../CHANGELOG.md).
2. Chạy các lệnh sau tại thư mục gốc.

```sh
bash build.sh
bash test.sh
bash package.sh
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
shasum -a 256 "Chop-${version}-macOS.pkg" Chop-macOS.zip
```

3. Script đóng gói đặt đích cài đặt là /Applications, bung gói để kiểm tra chữ ký cục bộ và so sánh tệp thực thi, sau đó kiểm tra ZIP. Các bước này chưa xác minh cài đặt thật hoặc công chứng Apple.
4. Kiểm tra danh sách tệp Git. Đính kèm PKG, ZIP và mã kiểm tra vào bản phát hành tương ứng. Không đưa ảnh thật, thông tin đăng nhập hay khoá ký vào Git.

[Trang chính](../README.md)
