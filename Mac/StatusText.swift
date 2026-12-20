import Foundation

/// Chinese for the status lines the sender (MacSender) and the receiver
/// (StreamReceiver) produce (fork). Those lines are English because they also
/// go to the log, which stays English for bug reports; the panel translates
/// them here, where it shows them. A line not in the table is shown as is.
enum StatusText {
    /// Whether this run shows Chinese (AppLanguage, or the system's language).
    static var uiIsChinese: Bool {
        Bundle.main.preferredLocalizations.first?.hasPrefix("zh") ?? false
    }

    static func display(_ text: String) -> String {
        display(text, chinese: uiIsChinese)
    }

    static func display(_ text: String, chinese: Bool) -> String {
        guard chinese else { return text }
        if let fixed = fixed[text] { return fixed }
        let range = NSRange(text.startIndex..., in: text)
        for (pattern, build) in templates {
            guard let match = pattern.firstMatch(in: text, range: range) else { continue }
            let groups = (1..<match.numberOfRanges).map { index -> String in
                Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
            }
            return build(groups)
        }
        return text
    }

    static func transport(_ label: String, chinese: Bool) -> String {
        chinese && label == "Cable" ? "线缆" : label
    }

    static func transport(_ label: String) -> String {
        transport(label, chinese: uiIsChinese)
    }

    private static let fixed: [String: String] = [
        // Sender (MacSender, SenderController)
        "Starting…": "正在启动…",
        "Screen Recording permission needed — see Permissions below": "需要屏幕录制权限，请看下方的「权限」",
        "Extending — grant Accessibility for touch input": "正在扩展。触控输入需要授权辅助功能",
        "Video encoder unavailable — reconnect": "视频编码器不可用，请重新连接",
        "Preparing virtual display…": "正在准备虚拟显示器…",
        "Display blocked by saved macOS state — trying a fresh identity…": "显示器被 macOS 保存的状态挡住，正在换一个新身份重试…",
        "Capture could not be restarted": "无法重新开始采集画面",
        "Waiting for the device to connect…": "正在等待设备连接…",
        "Waiting for a USB device — plug in the iPhone or iPad…": "正在等待 USB 设备，请插上 iPhone 或 iPad…",
        "Waiting for the Android device — plug it in…": "正在等待 Android 设备，请插上它…",
        "Unlock the Android device to connect over USB…": "请解锁 Android 设备，才能通过 USB 连接…",
        "Device found — open the OpenDisplay app on it…": "已找到设备，请在设备上打开 OpenDisplay…",
        "Install OpenDisplay on the Android device and allow it to use the USB accessory": "请在 Android 设备上安装 OpenDisplay，并允许它使用 USB 配件",
        // Receiver (StreamReceiver)
        "Ready to connect": "可以连接",
        "Connected": "已连接",
        "Stopped": "已停止",
        "Closed": "已关闭",
        "Asleep — resumes on wake": "已睡眠，唤醒后继续",
        "Listener failed — restarting…": "监听失败，正在重启…",
    ]

    private static func rule(_ pattern: String, _ build: @escaping ([String]) -> String)
        -> (NSRegularExpression, ([String]) -> String) {
        // The patterns are constants: a typo is a programming error.
        (try! NSRegularExpression(pattern: "^" + pattern + "$"), build)
    }

    private static func kind(_ kind: String) -> String { kind == "device" ? "设备" : kind }

    private static let templates: [(NSRegularExpression, ([String]) -> String)] = [
        rule(#"Connected to (.+)"#) { "已连接到 \($0[0])" },
        rule(#"Extending to (.+) \((\d+)×(\d+)\)"#) { "正在扩展到\(spaced(kind($0[0])))（\($0[1])×\($0[2])）" },
        rule(#"Mirroring to (.+) \((\d+)×(\d+)\)"#) { "正在镜像到\(spaced(kind($0[0])))（\($0[1])×\($0[2])）" },
        rule(#"(.+) is asleep — reconnects when it wakes…"#) { "\($0[0]) 正在睡眠，唤醒后会重新连接…" },
        rule(#"Waiting for receiver at (.+)…"#) { "正在等待 \($0[0]) 上的接收端…" },
        rule(#"Connection lost — retrying for (\d+)s…"#) { "连接已断开，\($0[0]) 秒内会继续重试…" },
        rule(#"(.+) is silent — keeping the display \(app in background or brief stall\)"#) {
            "\($0[0]) 没有响应，显示器先保留（App 在后台或短暂卡顿）"
        },
        rule(#"Failed: (.*)"#) { "失败：\($0[0])" },
        rule(#"Stream reconfiguration failed: (.*)"#) { "重新配置串流失败：\($0[0])" },
        rule(#"Capture stopped: (.*)"#) { "画面采集已停止：\($0[0])" },
        rule(#"USB connection failed: (.*)"#) { "USB 连接失败：\($0[0])" },
        rule(#"Receiving (\d+)×(\d+)"#) { "正在接收 \($0[0])×\($0[1])" },
        rule(#"Listener failed: (.*)"#) { "监听失败：\($0[0])" },
    ]

    /// A Latin device kind ("Mac", "iPad") gets a space after the Chinese
    /// verb; "设备" does not.
    private static func spaced(_ kind: String) -> String {
        kind.unicodeScalars.first.map { $0.isASCII } == true ? " \(kind)" : kind
    }
}
