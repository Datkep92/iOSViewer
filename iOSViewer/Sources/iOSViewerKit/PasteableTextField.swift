import UIKit
import UniformTypeIdentifiers

/// Ô nhập cho phép Dán/Sao chép kể cả khi che nội dung (mật khẩu) hoặc dùng
/// bàn phím số (ID máy). iOS ẩn các mục này trong menu chỉnh sửa mặc định,
/// nên lớp này bật lại để người dùng vẫn có thể dán bằng menu giữ lâu.
public final class PasteableTextField: UITextField {
    public override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        switch action {
        case #selector(UIResponderStandardEditActions.paste(_:)),
             #selector(UIResponderStandardEditActions.copy(_:)),
             #selector(UIResponderStandardEditActions.cut(_:)),
             #selector(UIResponderStandardEditActions.select(_:)),
             #selector(UIResponderStandardEditActions.selectAll(_:)):
            return true
        default:
            return super.canPerformAction(action, withSender: sender)
        }
    }
}

/// Kết quả đọc bộ nhớ tạm: nội dung (nếu có) và cách đọc được, để nhật ký của
/// ứng dụng nói rõ vì sao dán không thành công thay vì im lặng.
public struct ClipboardReadResult {
    public let text: String?
    public let detail: String

    public var succeeded: Bool { text != nil }
}

/// Đọc văn bản trong bộ nhớ tạm bằng nhiều đường. Trên iOS 16 một ứng dụng có
/// thể bị chặn đọc bộ nhớ tạm (tuỳ chọn «Dán từ ứng dụng khác» trong Cài đặt),
/// hoặc một ứng dụng quản lý clipboard can thiệp vào UIPasteboard.string, nên
/// thử lần lượt và ghi lại đường nào đọc được.
public enum ClipboardReader {
    public static func readText(from board: UIPasteboard = .general) -> ClipboardReadResult {
        if let text = board.string, !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.string")
        }
        if let text = board.strings?.first, !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.strings")
        }
        let plainTextType = UTType.utf8PlainText.identifier
        if let data = board.data(forPasteboardType: plainTextType),
           let text = String(data: data, encoding: .utf8), !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua data(forPasteboardType:)")
        }
        for item in board.items {
            for value in item.values {
                if let text = value as? String, !text.isEmpty {
                    return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.items")
                }
            }
        }
        let types = board.types
        let kind = types.isEmpty ? "bộ nhớ tạm trống" : "chỉ có loại \(types.joined(separator: ", "))"
        return ClipboardReadResult(text: nil, detail: "không có văn bản để dán (\(kind))")
    }
}
