import XCTest

/// Status lines are produced in English (they also go to the log) and
/// translated only where the panel shows them.
final class StatusTextTests: XCTestCase {
    private func zh(_ text: String) -> String { StatusText.display(text, chinese: true) }

    func testFixedSenderTexts() {
        XCTAssertEqual(zh("Starting…"), "正在启动…")
        XCTAssertEqual(zh("Waiting for the device to connect…"), "正在等待设备连接…")
        XCTAssertEqual(zh("Screen Recording permission needed — see Permissions below"),
                       "需要屏幕录制权限，请看下方的「权限」")
        XCTAssertEqual(zh("Preparing virtual display…"), "正在准备虚拟显示器…")
        XCTAssertEqual(zh("Device found — open the OpenDisplay app on it…"),
                       "已找到设备，请在设备上打开 OpenDisplay…")
        XCTAssertEqual(zh("Waiting for a USB device — plug in the iPhone or iPad…"),
                       "正在等待 USB 设备，请插上 iPhone 或 iPad…")
    }

    func testFixedReceiverTexts() {
        XCTAssertEqual(zh("Ready to connect"), "可以连接")
        XCTAssertEqual(zh("Connected"), "已连接")
        XCTAssertEqual(zh("Stopped"), "已停止")
        XCTAssertEqual(zh("Closed"), "已关闭")
        XCTAssertEqual(zh("Asleep — resumes on wake"), "已睡眠，唤醒后继续")
        XCTAssertEqual(zh("Listener failed — restarting…"), "监听失败，正在重启…")
    }

    func testConnectedToKeepsTheName() {
        XCTAssertEqual(zh("Connected to Joey's MacBook Air"), "已连接到 Joey's MacBook Air")
    }

    func testExtendingAndMirroring() {
        XCTAssertEqual(zh("Extending to Mac (2558×1608)"), "正在扩展到 Mac（2558×1608）")
        XCTAssertEqual(zh("Mirroring to iPad (2048×1536)"), "正在镜像到 iPad（2048×1536）")
        XCTAssertEqual(zh("Extending to device (1920×1080)"), "正在扩展到设备（1920×1080）")
    }

    func testNamedWaits() {
        XCTAssertEqual(zh("Joey's iPad is asleep — reconnects when it wakes…"),
                       "Joey's iPad 正在睡眠，唤醒后会重新连接…")
        XCTAssertEqual(zh("Waiting for receiver at joey’s Mac Mini…"),
                       "正在等待 joey’s Mac Mini 上的接收端…")
        XCTAssertEqual(zh("Connection lost — retrying for 20s…"), "连接已断开，20 秒内会继续重试…")
        XCTAssertEqual(zh("Joey's iPad is silent — keeping the display (app in background or brief stall)"),
                       "Joey's iPad 没有响应，显示器先保留（App 在后台或短暂卡顿）")
    }

    func testErrorsKeepTheirDetail() {
        XCTAssertEqual(zh("Failed: The operation couldn’t be completed."), "失败：The operation couldn’t be completed.")
        XCTAssertEqual(zh("Stream reconfiguration failed: -12903"), "重新配置串流失败：-12903")
        XCTAssertEqual(zh("Capture stopped: 未知错误"), "画面采集已停止：未知错误")
        XCTAssertEqual(zh("USB connection failed: usbmuxd result 4"), "USB 连接失败：usbmuxd result 4")
        XCTAssertEqual(zh("Listener failed: Address already in use"), "监听失败：Address already in use")
    }

    func testReceivingSize() {
        XCTAssertEqual(zh("Receiving 2558×1608"), "正在接收 2558×1608")
    }

    func testNameThatLooksLikeATemplateSurvives() {
        XCTAssertEqual(zh("Connected to Lab — Desk (2)"), "已连接到 Lab — Desk (2)")
    }

    func testUnknownTextIsShownAsIs() {
        XCTAssertEqual(zh("Something new — not in the table"), "Something new — not in the table")
    }

    func testEnglishLeavesEverythingAlone() {
        XCTAssertEqual(StatusText.display("Connected to Joey's MacBook Air", chinese: false),
                       "Connected to Joey's MacBook Air")
        XCTAssertEqual(StatusText.display("Ready to connect", chinese: false), "Ready to connect")
    }

    func testTransportLabels() {
        XCTAssertEqual(StatusText.transport("Cable", chinese: true), "线缆")
        XCTAssertEqual(StatusText.transport("USB", chinese: true), "USB")
        XCTAssertEqual(StatusText.transport("WiFi", chinese: true), "WiFi")
        XCTAssertEqual(StatusText.transport("Cable", chinese: false), "Cable")
    }
}
