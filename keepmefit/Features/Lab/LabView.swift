import SwiftUI

struct LabView: View {
    @EnvironmentObject var healthManager: HealthKitManager
    @State private var showSettings = false
    @State private var targetWeight: Double = 65.0
    @State private var currentWeight: Double?
    @State private var projectedDate: Date?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    healthSyncCard
                        .slideIn(delay: 0.1)
                    
                    weightTargetCard
                        .slideIn(delay: 0.2)
                    
                    weightProjectionCard
                        .slideIn(delay: 0.3)
                    
                    exportCard
                        .slideIn(delay: 0.4)
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .background(
                LinearGradient(
                    colors: [Color.purple.opacity(0.1), Color.blue.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Lab")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(.primary)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
        }
    }
    
    private var healthSyncCard: some View {
        LiquidGlassCard {
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "heart.fill")
                        .font(.title2)
                        .foregroundStyle(.red)
                    
                    Text("Apple Health")
                        .font(.headline)
                    
                    Spacer()
                    
                    if healthManager.isAuthorized {
                        Label("Connected", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
                
                if !healthManager.isAuthorized {
                    Text("Connect to sync weight, calories burned, and export nutrition data")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Button {
                        healthManager.requestAuthorization()
                    } label: {
                        Label("Connect Apple Health", systemImage: "heart.circle")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.gradient)
                            .cornerRadius(12)
                    }
                } else {
                    VStack(spacing: 12) {
                        SyncStatusRow(
                            icon: "scalemass.fill",
                            title: "Weight",
                            status: "Importing",
                            lastSync: healthManager.lastWeightSync
                        )
                        
                        SyncStatusRow(
                            icon: "flame.fill",
                            title: "Calories Burned",
                            status: "Importing",
                            lastSync: healthManager.lastCaloriesSync
                        )
                        
                        SyncStatusRow(
                            icon: "fork.knife",
                            title: "Nutrition",
                            status: "Exporting",
                            lastSync: healthManager.lastNutritionExport
                        )
                    }
                    
                    Button {
                        healthManager.syncAll()
                    } label: {
                        Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.top, 4)
                }
            }
        }
    }
    
    private var weightTargetCard: some View {
        LiquidGlassCard {
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "target")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    
                    Text("Weight Target")
                        .font(.headline)
                    
                    Spacer()
                }
                
                HStack(spacing: 24) {
                    VStack(spacing: 4) {
                        Text("Current")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        if let current = currentWeight {
                            Text("\(String(format: "%.1f", current)) kg")
                                .font(.title2.bold())
                        } else {
                            Text("--")
                                .font(.title2.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Image(systemName: "arrow.right")
                        .foregroundStyle(.secondary)
                    
                    VStack(spacing: 4) {
                        Text("Target")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Text("\(String(format: "%.1f", targetWeight)) kg")
                            .font(.title2.bold())
                            .foregroundStyle(.green)
                    }
                    
                    Spacer()
                    
                    if let current = currentWeight {
                        let diff = current - targetWeight
                        VStack(spacing: 4) {
                            Text("To go")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            Text("\(String(format: "%.1f", abs(diff))) kg")
                                .font(.title2.bold())
                                .foregroundStyle(diff > 0 ? .orange : .green)
                        }
                    }
                }
                
                Divider()
                
                VStack(spacing: 8) {
                    HStack {
                        Text("Set target weight")
                            .font(.subheadline)
                        Spacer()
                        Text("\(String(format: "%.1f", targetWeight)) kg")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    
                    Slider(value: $targetWeight, in: 40...150, step: 0.5)
                        .tint(.green)
                }
            }
        }
        .onAppear {
            currentWeight = 72.5
        }
    }
    
    private var weightProjectionCard: some View {
        LiquidGlassCard {
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title2)
                        .foregroundStyle(.purple)
                    
                    Text("Weight Projection")
                        .font(.headline)
                    
                    Spacer()
                }
                
                if let current = currentWeight {
                    let avgDeficit = 350
                    let weightToLose = current - targetWeight
                    let daysNeeded = Int((weightToLose * 7700) / Double(avgDeficit))
                    let projectedDate = Calendar.current.date(byAdding: .day, value: daysNeeded, to: Date())
                    
                    VStack(spacing: 12) {
                        HStack {
                            ProjectionStat(
                                label: "Avg. Daily Deficit",
                                value: "\(avgDeficit) kcal",
                                color: .orange
                            )
                            
                            ProjectionStat(
                                label: "Est. Days",
                                value: "\(max(0, daysNeeded))",
                                color: .blue
                            )
                        }
                        
                        if let date = projectedDate, daysNeeded > 0 {
                            HStack {
                                Image(systemName: "calendar")
                                    .foregroundStyle(.green)
                                
                                Text("Estimated goal date:")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                
                                Text(date, style: .date)
                                    .font(.subheadline.weight(.semibold))
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.green.opacity(0.1))
                            )
                        } else if weightToLose <= 0 {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                Text("You've reached your goal!")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.green.opacity(0.1))
                            )
                        }
                    }
                    
                    Text("Based on your calorie deficit trend over the past 30 days")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.title)
                            .foregroundStyle(.secondary)
                        
                        Text("Sync weight from Apple Health to see projections")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical)
                }
            }
        }
    }
    
    private var exportCard: some View {
        LiquidGlassCard {
            VStack(spacing: 16) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title2)
                        .foregroundStyle(.blue)
                    
                    Text("Export Data")
                        .font(.headline)
                    
                    Spacer()
                }
                
                Text("Export your nutrition data to Apple Health to track your daily intake alongside other health metrics.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Button {
                    healthManager.exportNutritionData()
                } label: {
                    Label("Export to Apple Health", systemImage: "heart.text.square")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue.gradient)
                        .cornerRadius(10)
                }
            }
        }
    }
}

struct SyncStatusRow: View {
    let icon: String
    let title: String
    let status: String
    let lastSync: Date?
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 24)
            
            Text(title)
                .font(.subheadline)
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                if let sync = lastSync {
                    Text(sync, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

struct ProjectionStat: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold().monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.1))
        )
    }
}

#Preview {
    LabView()
        .environmentObject(HealthKitManager())
}
