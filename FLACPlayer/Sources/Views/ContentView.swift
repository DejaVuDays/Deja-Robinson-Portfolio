import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()
                iPodShellView()
                    .frame(
                        width: shellWidth(for: geo.size),
                        height: shellHeight(for: geo.size)
                    )
            }
        }
    }

    // Keep iPod aspect ratio (approx 1 : 1.72) fitting inside the screen.
    private func shellWidth(for size: CGSize) -> CGFloat {
        let aspectRatio: CGFloat = 1 / 1.72
        let fromHeight = size.height * aspectRatio
        return min(size.width * 0.92, fromHeight)
    }

    private func shellHeight(for size: CGSize) -> CGFloat {
        return shellWidth(for: size) * 1.72
    }
}
