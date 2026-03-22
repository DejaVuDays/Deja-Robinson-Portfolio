import SwiftUI

struct MenuItem {
    let label: String
    let detail: String?
    let chevron: Bool
}

/// Generic scrollable list used for all iPod menu screens.
struct MenuListView: View {
    let items: [MenuItem]
    let selectedIndex: Int

    private let rowHeight: CGFloat = 22

    var body: some View {
        GeometryReader { geo in
            if items.isEmpty {
                emptyState
            } else {
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                                MenuRowView(item: item, isSelected: idx == selectedIndex)
                                    .frame(height: rowHeight)
                                    .id(idx)
                                Divider()
                                    .background(Color(white: 0.22))
                            }
                        }
                    }
                    .onChange(of: selectedIndex) { newIdx in
                        withAnimation(.linear(duration: 0.05)) {
                            proxy.scrollTo(newIdx, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack {
            Spacer()
            Text("No items")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.45))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Menu Row

private struct MenuRowView: View {
    let item: MenuItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(item.label)
                .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .black : .white)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 2)

            if let detail = item.detail {
                Text(detail)
                    .font(.system(size: 9))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : .white.opacity(0.5))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            if item.chevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 7, weight: .semibold))
                    .foregroundColor(isSelected ? .black.opacity(0.7) : .white.opacity(0.45))
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            isSelected
                ? LinearGradient(
                    colors: [Color(red: 0.25, green: 0.47, blue: 0.99), Color(red: 0.13, green: 0.30, blue: 0.92)],
                    startPoint: .top,
                    endPoint: .bottom
                  )
                : LinearGradient(
                    colors: [Color.black, Color.black],
                    startPoint: .top,
                    endPoint: .bottom
                  )
        )
    }
}
