import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @Namespace private var animation
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                HomeView()
                    .tag(0)
                
                AddMealView()
                    .tag(1)
                
                LabView()
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            
            LiquidGlassTabBar(selectedTab: $selectedTab, animation: animation)
        }
        .ignoresSafeArea(.keyboard)
    }
}

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: Int
    var animation: Namespace.ID
    
    let tabs = [
        TabItem(icon: "house.fill", title: "Home"),
        TabItem(icon: "plus.circle.fill", title: "Add"),
        TabItem(icon: "flask.fill", title: "Lab")
    ]
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, tab in
                TabButton(
                    tab: tab,
                    isSelected: selectedTab == index,
                    animation: animation
                ) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        selectedTab = index
                    }
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(
            LiquidGlassBackground()
        )
        .padding(.horizontal, 40)
        .padding(.bottom, 20)
    }
}

struct TabItem {
    let icon: String
    let title: String
}

struct TabButton: View {
    let tab: TabItem
    let isSelected: Bool
    var animation: Namespace.ID
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        Capsule()
                            .fill(Color.accentColor.opacity(0.2))
                            .frame(width: 50, height: 30)
                            .matchedGeometryEffect(id: "TAB_HIGHLIGHT", in: animation)
                    }
                    
                    Image(systemName: tab.icon)
                        .font(.system(size: 20, weight: isSelected ? .bold : .regular))
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                        .scaleEffect(isSelected ? 1.1 : 1.0)
                }
                
                Text(tab.title)
                    .font(.caption2)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    MainTabView()
        .environmentObject(AuthManager())
        .environmentObject(HealthKitManager())
        .environmentObject(MealStore())
}
