# Chớp 1.5.5 cho Windows

- Bộ cài và bản Portable đều kèm giấy phép MIT trong `LICENSE.txt` và thông tin thư viện trong `THIRD-PARTY.txt`.
- Khi chụp để đọc chữ hoặc mã QR, Chớp giữ cửa sổ chính ẩn. Thông báo nhỏ tự tắt sau 1,6 giây.
- Bảng điều khiển mở gọn hơn và co giãn sát bốn cạnh cửa sổ.

**Tác giả · Lê Kim Phi**. Chọn **Giới thiệu Chớp** (**About Us**) ở bảng điều khiển hoặc từ menu chuột phải của biểu tượng Chớp cạnh đồng hồ. Chọn **Xem trên GitHub** để mở kho mã nguồn trong trình duyệt mặc định. Nút **Chép thông tin phiên bản** sao chép tên ứng dụng, nền tảng, phiên bản và số bản dựng. Đóng bằng **Xong** hoặc **Esc**.

Chớp chạy trên Windows 10 và 11 x64. Ứng dụng dùng [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/) để hiển thị giao diện. Nếu máy chưa có thành phần này, lần mở đầu tiên có thể yêu cầu kết nối Internet để cài đặt.

## Cài đặt

Tải một trong hai gói từ [bản phát hành 1.5.5](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.5.5). Nếu tự biên dịch, các gói nằm trong thư mục `dist`.

| Gói | Cách dùng |
| --- | --- |
| `Chop-1.5.5-Windows-x64-Setup.exe` | Chạy bộ cài và chọn ngôn ngữ. Chớp được cài cho tài khoản hiện tại tại `%LOCALAPPDATA%\Programs\Chop` và có lối tắt trong Start. Khởi động cùng Windows được chọn sẵn. Có thể bỏ chọn hoặc thêm lối tắt ngoài màn hình. |
| `Chop-1.5.5-Windows-x64-Portable.zip` | Giải nén vào thư mục riêng rồi mở `Chop.exe`. Không cần chạy bộ cài. Các tùy chọn vẫn được lưu trong hồ sơ người dùng Windows. Nếu đã bật khởi động cùng Windows, hãy tắt trước khi di chuyển hoặc xóa thư mục. |

Bộ cài chạy với quyền người dùng thông thường. Bản này chưa ký số nên Windows SmartScreen có thể hiện cảnh báo. Kiểm tra nguồn tệp trước khi chạy. Có thể dùng `Get-FileHash .\Chop-1.5.5-Windows-x64-Setup.exe` trong PowerShell để đối chiếu với [SHA256SUMS.txt](https://github.com/lekkmphi/Chop-macOS/releases/download/v1.5.5/SHA256SUMS.txt).

## Chụp và chỉnh sửa

1. Nhấn **Ctrl + Shift + 2** và kéo chọn vùng. Nhấn **Esc** để hủy.
2. Trong trình sửa ảnh, nhấn **T**, bấm lên ảnh rồi gõ trực tiếp. Chọn phông, cỡ chữ từ 8 đến 256 px, màu hoặc chữ đậm trên thanh công cụ. **Shift + Enter** xuống dòng, **Enter** hoàn tất, **Esc** hủy lần sửa. Dùng **V** để di chuyển chú thích hoặc nhấp đúp để sửa chữ.
3. Nhấn **A** để vẽ mũi tên, **C** rồi kéo và nhấn **Enter** để cắt. Dùng **Z** để che kín thông tin riêng tư. Kiểm tra ảnh trước khi gửi. **Ctrl + Z** hoàn tác và **Ctrl + Y** làm lại.
4. **Ctrl + S** lưu PNG. Nút **Xuất** cho phép chọn thêm JPEG hoặc PDF. **Ctrl + C** chép ảnh và mặc định ẩn cửa sổ sau khi chép thành công. Khi đang nhập chữ, nhấn **Enter** trước khi chép ảnh.

| Thao tác | Cách dùng |
| --- | --- |
| Chụp màn hình có con trỏ | **Ctrl + Shift + 1** |
| Đọc chữ hoặc mã QR | **Ctrl + Alt + O**, kéo chọn vùng rồi dán kết quả bằng **Ctrl + V** |
| Chụp cửa sổ đang hoạt động, hẹn 5 giây hoặc chụp lại vùng trước | Dùng bảng điều khiển hoặc nhấp phải biểu tượng Chớp cạnh đồng hồ |
| Mở PNG hoặc JPEG | **Ctrl + O** |
| Dán ảnh | **Ctrl + V** ở bảng điều khiển để mở ảnh hoặc trong trình sửa để chèn ảnh |
| Đổi phím, ngôn ngữ, tự cuộn, khởi động và hành vi sau khi sao chép | Mở **Cài đặt** bằng **Ctrl + ,** |

Để đổi phím, bấm vào ô tương ứng rồi nhấn **Ctrl** hoặc **Alt** cùng chữ cái hay số, có thể thêm **Shift**. Dùng **Backspace** để bỏ phím và **Esc** để hủy. Nếu phím hiện màu đỏ, hãy chọn tổ hợp khác hoặc chọn **Khôi phục phím mặc định**.

## Chụp cuộn và đọc chữ

- Chọn **Chụp cuộn**, kéo vùng từ 80 × 80 px trở lên, bỏ qua tiêu đề và thanh cố định. Cuộn chậm xuống, giữ một phần nội dung cũ trong mỗi khung hình. Nhấn **Esc** hoặc chọn **Dừng cuộn** từ khay hệ thống để ghép. Có thể bật tự cuộn trong Cài đặt. Một số ứng dụng không nhận lệnh cuộn tự động.
- Chớp tìm mã QR trước. Với văn bản tiếng Việt, chọn **Cài đặt → Ngôn ngữ đọc chữ → Tiếng Việt** (English **Settings → OCR language → Tiếng Việt**). Đây là mặc định với giao diện tiếng Việt. Tesseract và dữ liệu tiếng Việt được đóng gói trong ứng dụng, chạy trên máy và không cần PowerShell hay gói ngôn ngữ Windows.
- Để dùng ngôn ngữ khác, chọn **Theo Windows** (mặc định với giao diện tiếng Anh). Chế độ này dùng Windows OCR qua Windows PowerShell, tạo một tệp PNG tạm và xóa sau khi xử lý. Kiểm tra các ngôn ngữ hỗ trợ trong **Settings → Time & language → Language & region**.
- Nếu chữ nhỏ, hãy phóng to trước khi chụp, chọn một khối chữ và kiểm tra lại dấu, con số, ký hiệu đặc biệt trước khi dùng. Giới hạn ảnh là 60 triệu điểm ảnh. Chụp cuộn có thể dừng sớm nếu không tìm được phần trùng khớp.

## Thoát, cập nhật và gỡ bỏ

Nút **X** ẩn cửa sổ. Nhấp biểu tượng Chớp cạnh đồng hồ để mở lại. Lưu ảnh trước khi thoát vì Chớp không tự lưu bản nháp. Nhấp phải biểu tượng và chọn **Thoát** trước khi chạy bộ cài mới hoặc gỡ Chớp trong **Settings → Apps**. Bản ZIP chỉ cần thoát rồi xóa thư mục đã giải nén.

## Biên dịch và kiểm tra

Trong thư mục `Windows`, dùng Bash, Go 1.26.3 trở lên, NSIS 3 Unicode với `makensis`, Info-ZIP và `shasum` hoặc `sha256sum`. Lần đầu cần mạng để tải các thư viện Go.

```bash
bash build.sh
```

Tập lệnh tạo biểu tượng và thông tin phiên bản, chạy kiểm thử ảnh, kiểm tra mã cho Windows x64, biên dịch ứng dụng rồi đóng gói bộ cài và bản ZIP. Các tệp đầu ra nằm trong `dist`.

Chạy `node --test tests/ocr.test.cjs` với Node.js 20 trở lên để thử nhận dạng ảnh tiếng Việt bằng chính bộ đọc đóng gói. Thông tin nguồn và giấy phép nằm trong `ui/ocr`.

Phiên bản này được biên dịch trên macOS. Kiểm thử xử lý ảnh, giao diện trong trình duyệt và kiểm tra tệp đóng gói đã hoàn tất. Cần kiểm tra trực tiếp trên Windows các thao tác cài và gỡ, đăng nhập lại, phím tắt toàn hệ thống, chụp nhiều màn hình, chép ảnh vào Paint và OCR.

## Giấy phép

Mã nguồn và tài liệu của Chớp được cấp phép theo [MIT](../LICENSE), © 2026 Lê Kim Phi. Khi phân phối lại, hãy giữ thông báo bản quyền và giấy phép đi kèm.

[Biểu tượng Lucide](ui/lucide-license.txt), [Tesseract.js Core và dữ liệu tiếng Việt](ui/ocr/NOTICE) cùng các thư viện Go giữ giấy phép riêng. Xem [Apache 2.0](ui/ocr/LICENSE) cho bộ OCR và `THIRD-PARTY.txt` trong gói Windows để biết thêm chi tiết.
