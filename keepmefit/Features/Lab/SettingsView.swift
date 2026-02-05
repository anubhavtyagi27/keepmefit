import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authManager: AuthManager
    @Environment(\.dismiss) var dismiss
    
    @AppStorage("dailyCalorieTarget") private var dailyCalorieTarget = 2000
    @AppStorage("proteinTarget") private var proteinTarget = 80
    @AppStorage("carbsTarget") private var carbsTarget = 200
    @AppStorage("fatTarget") private var fatTarget = 65
    @AppStorage("userName") private var userName = ""
    
    @State private var showingSignOutAlert = false
    
    var body: some View {
        NavigationStack {
            List {
                Section("Profile") {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.gray)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            TextField("Your Name", text: $userName)
                                .font(.headline)
                            
                            if let email = authManager.userEmail {
                                Text(email)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Daily Targets") {
                    Stepper(value: $dailyCalorieTarget, in: 1000...4000, step: 50) {
                        HStack {
                            Label("Calories", systemImage: "flame.fill")
                            Spacer()
                            Text("\(dailyCalorieTarget) kcal")
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Stepper(value: $proteinTarget, in: 20...300, step: 5) {
                        HStack {
                            Label("Protein", systemImage: "p.circle.fill")
                            Spacer()
                            Text("\(proteinTarget)g")
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Stepper(value: $carbsTarget, in: 50...500, step: 10) {
                        HStack {
                            Label("Carbs", systemImage: "c.circle.fill")
                            Spacer()
                            Text("\(carbsTarget)g")
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Stepper(value: $fatTarget, in: 20...200, step: 5) {
                        HStack {
                            Label("Fat", systemImage: "f.circle.fill")
                            Spacer()
                            Text("\(fatTarget)g")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                Section("Preferences") {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: {
                        Label("Notifications", systemImage: "bell.fill")
                    }
                    
                    NavigationLink {
                        UnitsSettingsView()
                    } label: {
                        Label("Units", systemImage: "ruler")
                    }
                }
                
                Section("Data") {
                    NavigationLink {
                        DataExportView()
                    } label: {
                        Label("Export Data", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        // Clear cache
                    } label: {
                        Label("Clear Cache", systemImage: "trash")
                    }
                }
                
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    Link(destination: URL(string: "https://keepmefit.app/privacy")!) {
                        Label("Privacy Policy", systemImage: "lock.shield")
                    }
                    
                    Link(destination: URL(string: "https://keepmefit.app/terms")!) {
                        Label("Terms of Service", systemImage: "doc.text")
                    }
                }
                
                Section {
                    Button(role: .destructive) {
                        showingSignOutAlert = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    authManager.signOut()
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
        }
    }
}

struct NotificationSettingsView: View {
    @AppStorage("mealReminders") private var mealReminders = true
    @AppStorage("streakReminders") private var streakReminders = true
    @AppStorage("weeklyReport") private var weeklyReport = true
    
    var body: some View {
        List {
            Section("Reminders") {
                Toggle("Meal Logging Reminders", isOn: $mealReminders)
                Toggle("Streak Reminders", isOn: $streakReminders)
            }
            
            Section("Reports") {
                Toggle("Weekly Progress Report", isOn: $weeklyReport)
            }
        }
        .navigationTitle("Notifications")
    }
}

struct UnitsSettingsView: View {
    @AppStorage("weightUnit") private var weightUnit = "kg"
    @AppStorage("heightUnit") private var heightUnit = "cm"
    
    var body: some View {
        List {
            Section {
                Picker("Weight", selection: $weightUnit) {
                    Text("Kilograms (kg)").tag("kg")
                    Text("Pounds (lb)").tag("lb")
                }
                
                Picker("Height", selection: $heightUnit) {
                    Text("Centimeters (cm)").tag("cm")
                    Text("Feet & Inches").tag("ft")
                }
            }
        }
        .navigationTitle("Units")
    }
}

struct DataExportView: View {
    @State private var isExporting = false
    @State private var exportComplete = false
    
    var body: some View {
        List {
            Section {
                Button {
                    exportData(format: "csv")
                } label: {
                    Label("Export as CSV", systemImage: "tablecells")
                }
                
                Button {
                    exportData(format: "json")
                } label: {
                    Label("Export as JSON", systemImage: "curlybraces")
                }
            } footer: {
                Text("Export all your meal logs and nutrition data")
            }
            
            if isExporting {
                Section {
                    HStack {
                        ProgressView()
                        Text("Preparing export...")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            if exportComplete {
                Section {
                    Label("Export ready!", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("Export Data")
    }
    
    private func exportData(format: String) {
        isExporting = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isExporting = false
            exportComplete = true
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AuthManager())
}
