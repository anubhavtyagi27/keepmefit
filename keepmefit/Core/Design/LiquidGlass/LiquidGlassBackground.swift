import SwiftUI

struct LiquidGlassBackground: View {
    var cornerRadius: CGFloat = 24
    var blurRadius: CGFloat = 20
    var opacity: Double = 0.8
    
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.5),
                                Color.white.opacity(0.1),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

struct LiquidGlassCard<Content: View>: View {
    let content: Content
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20
    
    init(padding: CGFloat = 16, cornerRadius: CGFloat = 20, @ViewBuilder content: () -> Content) {
        self.content = content()
        self.padding = padding
        self.cornerRadius = cornerRadius
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(LiquidGlassBackground(cornerRadius: cornerRadius))
    }
}

struct LiquidGlassButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    var isDestructive: Bool = false
    
    init(_ title: String, icon: String? = nil, isDestructive: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.isDestructive = isDestructive
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.body.weight(.semibold))
                }
                Text(title)
                    .fontWeight(.semibold)
            }
            .foregroundStyle(isDestructive ? .red : .primary)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(LiquidGlassBackground(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

struct LiquidGlassTextField: View {
    let placeholder: String
    @Binding var text: String
    var icon: String? = nil
    
    var body: some View {
        HStack(spacing: 12) {
            if let icon = icon {
                Image(systemName: icon)
                    .foregroundStyle(.secondary)
            }
            
            TextField(placeholder, text: $text)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(LiquidGlassBackground(cornerRadius: 12))
    }
}

#Preview {
    ZStack {
        LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)], startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
        
        VStack(spacing: 20) {
            LiquidGlassCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Today's Progress")
                        .font(.headline)
                    Text("1,450 / 2,000 kcal")
                        .font(.title2.bold())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            LiquidGlassButton("Add Meal", icon: "plus") {
                print("Add meal")
            }
            
            LiquidGlassTextField(placeholder: "Search foods...", text: .constant(""), icon: "magnifyingglass")
        }
        .padding()
    }
}
