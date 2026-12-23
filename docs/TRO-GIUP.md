# Cài đặt, quyền và xử lý sự cố

## Kiểm tra bộ cài

Tải tệp từ [bản phát hành 1.2](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.2). Mở Terminal tại thư mục chứa tệp đã tải và chạy lệnh tương ứng.

```sh
shasum -a 256 Chop-1.2-macOS.pkg
shasum -a 256 Chop-macOS.zip
```

So sánh với dòng tương ứng trong **chop-v12-SHA256SUMS.txt** ở cùng bản phát hành. Nếu khác, dừng cài đặt và kiểm tra nguồn tải. Mã kiểm tra giúp phát hiện tệp thay đổi, không chứng minh danh tính nhà phát hành.

Ứng dụng dùng chữ ký cục bộ. Bộ cài chưa ký Developer ID và chưa được công chứng. Nếu macOS chặn tệp, có thể [biên dịch từ mã nguồn](DEVELOPMENT.md). Không cần tắt Gatekeeper toàn hệ thống.

## Quyền nào cần cho việc gì?

| Tác vụ | Quyền và cách kiểm tra |
| --- | --- |
| Mở, sửa và lưu ảnh có sẵn | Dùng hộp thoại chọn tệp của macOS. |
| Chụp vùng, cửa sổ, toàn màn hình, cuộn thủ công và OCR trực tiếp | Quyền riêng tư & Bảo mật → Ghi màn hình và âm thanh hệ thống. Chớp chỉ lấy ảnh tĩnh. |
| Cuộn tự động | Thêm quyền Trợ năng để gửi thao tác cuộn. Có thể dùng cuộn thủ công nếu không cấp quyền này. |
| Khởi động khi đăng nhập | Cài đặt chung → Mục đăng nhập và tiện ích mở rộng. Tên mục có thể khác theo phiên bản macOS. |

## Đã bật ghi màn hình nhưng vẫn bị hỏi

1. Lưu ảnh rồi thoát Chớp bằng ⌘Q. Đóng bảng điều khiển vẫn để ứng dụng chạy.
2. Xác nhận bản định dùng nằm ở **/Applications/Chop.app**. Tránh mở thêm bản trong Downloads hoặc ổ ngoài.
3. Mở lại từ Applications và thử **⇧⌘2**. Nếu vẫn lỗi sau khi cập nhật hoặc đổi vị trí, macOS có thể đang giữ quyền của bản cũ.
4. Trong **Privacy & Security → Screen & System Audio Recording**, chọn đúng mục Chop cũ, dùng dấu trừ để bỏ mục đó rồi dấu cộng để chọn bản hiện tại. Bật quyền và mở lại theo lời nhắc.

## Phím tắt không hoạt động

Thử chụp từ menu trước. Nếu thành công, mở **Cài đặt** của Chớp để xem phím có bị đánh dấu đỏ hay trùng với thao tác khác. Thoát ứng dụng đang giữ phím rồi mở lại Chớp, hoặc chọn một tổ hợp khác.

**⇧⌘3** thường dành cho chụp toàn màn hình của macOS. Nếu muốn chuyển phím này sang Chớp, vào **System Settings → Keyboard → Keyboard Shortcuts → Screenshots**, bỏ chọn đúng lệnh lưu toàn màn hình, sau đó gán lại trong Chớp. Muốn trả phím cho macOS, bỏ gán trong Chớp rồi bật lại lệnh hệ thống.

## Ảnh bị thiếu, lặp hoặc cửa sổ biến mất

- **Mất một đoạn khi ghép** — Chọn vùng hẹp hơn, loại thanh cố định, giảm tốc độ cuộn. Cuộn ngược một chút nếu thấy “Cuộn lại ↑”.
- **Dừng sớm** — Trang có thể đứng yên ba lần liên tiếp trong chế độ tự cuộn. Thử cuộn thủ công với trang tải chậm. Chia trang thành nhiều ảnh khi gần giới hạn 60 triệu pixel.
- **Cửa sổ đóng khi chép** — Đây là mặc định. Bỏ chọn **Đóng cửa sổ sau khi sao chép ảnh** trước khi chép nếu cần sửa tiếp.
- **OCR sai dấu** — Thử tăng cỡ chữ ở ứng dụng nguồn rồi chụp lại. Kiểm tra số tiền, mã và địa chỉ trước khi sử dụng.
- **App không xuất hiện khi đăng nhập** — Tìm biểu tượng trên thanh menu. Nếu không có, kiểm tra tuỳ chọn khởi động trong Chớp và quyền ở mục đăng nhập của macOS.

## Dữ liệu và gỡ cài đặt

Chớp xử lý ảnh trên máy. Quá trình chụp tạo PNG tạm rồi yêu cầu xoá sau khi đọc. Nếu bị buộc thoát giữa chừng, tệp tạm có thể còn lại. Ảnh, mã màu và chữ đã chép có thể được lưu bởi trình quản lý clipboard hoặc đồng bộ qua Universal Clipboard tùy cấu hình máy.

Để gỡ, tắt **Khởi động cùng macOS**, lưu ảnh, thoát Chớp và chuyển **Chop.app** trong Applications vào Thùng rác. Có thể gỡ riêng quyền của Chop trong Cài đặt hệ thống. Tệp ảnh đã xuất và tuỳ chọn đã lưu không tự mất khi xoá ứng dụng.

[Trang chính](../README.md) · [Hướng dẫn](HUONG-DAN.md)
