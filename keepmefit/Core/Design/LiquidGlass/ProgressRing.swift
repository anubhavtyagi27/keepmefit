import SwiftUI

struct ProgressRing: View {
    let progress: Double
    let target: Int
    let current: Int
    var size: CGFloat = 180
    var lineWidth: CGFloat = 16
    
    private var progressValue: Double {
        min(max(progress, 0), 1)
    }
    
    private var ringColor: Color {
        if progressValue >= 1.0 {
            return .orange
        } else if progressValue >= 0.8 {
            return .yellow
        } else {
            return .green
        }
    }
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    Color.gray.opacity(0.2),
                    lineWidth: lineWidth
                )
            
            Circle()
                .trim(from: 0, to: progressValue)
                .stroke(
                    AngularGradient(
                        colors: [ringColor.opacity(0.8), ringColor],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * progressValue)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.8, dampingFraction: 0.7), value: progressValue)
            
            Circle()
                .fill(ringColor)
                .frame(width: lineWidth, height: lineWidth)
                .offset(y: -size / 2)
                .opacity(progressValue > 0 ? 1 : 0)
            
            VStack(spacing: 4) {
                Text("\(current)")
                    .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                
                Text("of \(target) kcal")
                    .font(.system(size: size * 0.08))
                    .foregroundStyle(.secondary)
                
                if progressValue >= 1.0 {
                    Text("Goal reached!")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                        .padding(.top, 4)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct MacroProgressBar: View {
    let label: String
    let current: Double
    let target: Double
    let color: Color
    
    private var progress: Double {
        guard target > 0 else { return 0 }
        return min(current / target, 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(current))g / \(Int(target))g")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.2))
                    
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * progress)
                        .animation(.spring(response: 0.5), value: progress)
                }
            }
            .frame(height: 8)
        }
    }
}

#Preview {
    VStack(spacing: 40) {
        ProgressRing(progress: 0.72, target: 2000, current: 1440)
        
        VStack(spacing: 16) {
            MacroProgressBar(label: "Protein", current: 45, target: 80, color: .blue)
            MacroProgressBar(label: "Carbs", current: 120, target: 200, color: .orange)
            MacroProgressBar(label: "Fat", current: 35, target: 65, color: .purple)
        }
        .padding()
    }
    .padding()
}
