import AVKit
import SwiftUI

/// AirPlay / 蓝牙路由按钮：封装 AVRoutePickerView，点按调出系统路由选择器。
struct RoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = .systemBlue
        view.isRoutePickerVisible = true
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}
