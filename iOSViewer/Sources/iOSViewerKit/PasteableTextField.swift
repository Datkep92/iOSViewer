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

/// Vì sao đọc bộ nhớ tạm không thành công, để hộp thoại nói đúng điều cần làm
/// thay vì bảo «không có văn bản» trong khi bộ nhớ tạm đang có văn bản.
public enum ClipboardReadKind {
    /// Đọc được văn bản.
    case succeeded
    /// Bộ nhớ tạm không có gì.
    case empty
    /// Có loại văn bản nhưng mọi đường đọc đều bị chặn về nil.
    case blocked
    /// Có nội dung nhưng không phải văn bản.
    case noText
}

/// Kết quả đọc bộ nhớ tạm: nội dung (nếu có), cách đọc được và vì sao thất bại,
/// để nhật ký của ứng dụng nói rõ thay vì im lặng.
public struct ClipboardReadResult {
    public let text: String?
    public let detail: String
    public let kind: ClipboardReadKind

    public var succeeded: Bool { text != nil }
    public var blocked: Bool { kind == .blocked }

    public init(text: String?, detail: String, kind: ClipboardReadKind) {
        self.text = text
        self.detail = detail
        self.kind = kind
    }
}

/// Đọc văn bản trong bộ nhớ tạm bằng nhiều đường. Trên iOS 16 một ứng dụng có
/// thể bị chặn đọc bộ nhớ tạm (tuỳ chọn «Dán từ ứng dụng khác» trong Cài đặt),
/// hoặc một ứng dụng quản lý clipboard can thiệp vào UIPasteboard.string, nên
/// thử lần lượt và ghi lại đường nào đọc được. Khi mọi đường đều trả về nil mà
/// bộ nhớ tạm vẫn báo có loại văn bản thì kết luận là bị chặn, không phải trống.
public enum ClipboardReader {
    /// Từ khoá nhận biết một UTI là văn bản, kể cả khi không đọc được nội dung.
    private static let textTypeMarkers = ["text", "string", "rtf"]

    public static func readText(from board: UIPasteboard = .general) -> ClipboardReadResult {
        if let text = board.string, !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.string", kind: .succeeded)
        }
        if let text = board.strings?.first, !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.strings", kind: .succeeded)
        }
        let plainTextType = UTType.utf8PlainText.identifier
        if let data = board.data(forPasteboardType: plainTextType),
           let text = String(data: data, encoding: .utf8), !text.isEmpty {
            return ClipboardReadResult(text: text, detail: "đọc qua data(forPasteboardType:)", kind: .succeeded)
        }
        for item in board.items {
            for value in item.values {
                if let text = value as? String, !text.isEmpty {
                    return ClipboardReadResult(text: text, detail: "đọc qua UIPasteboard.items", kind: .succeeded)
                }
            }
        }
        let types = board.types
        if types.isEmpty {
            return ClipboardReadResult(text: nil, detail: "bộ nhớ tạm trống", kind: .empty)
        }
        let looksLikeText = types.contains { type in
            let lowered = type.lowercased()
            return textTypeMarkers.contains { lowered.contains($0) }
        }
        if looksLikeText {
            return ClipboardReadResult(text: nil,
                                       detail: "có văn bản nhưng bị chặn không đọc được",
                                       kind: .blocked)
        }
        return ClipboardReadResult(text: nil,
                                   detail: "không có văn bản để dán (chỉ có loại \(types.joined(separator: ", ")))",
                                   kind: .noText)
    }
}
