import SwiftUI

struct RollingDateSelector: View {
    @Binding var selectedDate: Date
    @State private var visibleDates: [Date] = []
    @State private var dragOffset: CGFloat = 0
    
    private let calendar = Calendar.current
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }()
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(visibleDates, id: \.self) { date in
                        DatePill(
                            date: date,
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            isToday: calendar.isDateInToday(date)
                        ) {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedDate = date
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .gesture(
                DragGesture()
                    .onEnded { value in
                        let threshold: CGFloat = 50
                        if value.translation.width > threshold {
                            loadEarlierDates()
                        }
                    }
            )
        }
        .onAppear {
            initializeDates()
        }
    }
    
    private func initializeDates() {
        visibleDates = (0..<5).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: Date())
        }.reversed()
    }
    
    private func loadEarlierDates() {
        guard let earliestDate = visibleDates.first,
              let newDates = (1...5).compactMap({ offset in
                  calendar.date(byAdding: .day, value: -offset, to: earliestDate)
              }) as [Date]? else { return }
        
        withAnimation(.spring(response: 0.4)) {
            visibleDates = newDates.reversed() + visibleDates
        }
    }
}

struct DatePill: View {
    let date: Date
    let isSelected: Bool
    let isToday: Bool
    let action: () -> Void
    
    private let calendar = Calendar.current
    
    private var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
    
    private var dayName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(dayName)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? .white : .secondary)
                
                Text(dayNumber)
                    .font(.headline)
                    .fontWeight(isSelected ? .bold : .medium)
                    .foregroundStyle(isSelected ? .white : .primary)
                
                if isToday {
                    Circle()
                        .fill(isSelected ? .white : .green)
                        .frame(width: 6, height: 6)
                } else {
                    Circle()
                        .fill(.clear)
                        .frame(width: 6, height: 6)
                }
            }
            .frame(width: 52, height: 72)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? AnyShapeStyle(Color.green.gradient) : AnyShapeStyle(Color.clear))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.ultraThinMaterial)
                            .opacity(isSelected ? 0 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

struct MonthYearPicker: View {
    @Binding var selectedDate: Date
    @Binding var isPresented: Bool
    
    @State private var selectedMonth: Int
    @State private var selectedYear: Int
    
    private let months = Calendar.current.monthSymbols
    private let years: [Int]
    
    init(selectedDate: Binding<Date>, isPresented: Binding<Bool>) {
        self._selectedDate = selectedDate
        self._isPresented = isPresented
        
        let calendar = Calendar.current
        let components = calendar.dateComponents([.month, .year], from: selectedDate.wrappedValue)
        self._selectedMonth = State(initialValue: components.month ?? 1)
        self._selectedYear = State(initialValue: components.year ?? 2024)
        
        let currentYear = calendar.component(.year, from: Date())
        self.years = Array((currentYear - 5)...(currentYear + 1))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Picker("Month", selection: $selectedMonth) {
                        ForEach(1...12, id: \.self) { month in
                            Text(months[month - 1])
                                .tag(month)
                        }
                    }
                    .pickerStyle(.wheel)
                    
                    Picker("Year", selection: $selectedYear) {
                        ForEach(years, id: \.self) { year in
                            Text(String(year))
                                .tag(year)
                        }
                    }
                    .pickerStyle(.wheel)
                }
                .padding()
            }
            .navigationTitle("Select Month")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        applySelection()
                        isPresented = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.height(300)])
    }
    
    private func applySelection() {
        var components = DateComponents()
        components.year = selectedYear
        components.month = selectedMonth
        components.day = 1
        
        if let newDate = Calendar.current.date(from: components) {
            selectedDate = newDate
        }
    }
}

struct MonthYearFilterButton: View {
    @Binding var selectedDate: Date
    @State private var showPicker = false
    
    private var displayText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedDate)
    }
    
    var body: some View {
        Button {
            showPicker = true
        } label: {
            HStack(spacing: 6) {
                Text(displayText)
                    .font(.subheadline.weight(.medium))
                
                Image(systemName: "chevron.down")
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
            )
        }
        .sheet(isPresented: $showPicker) {
            MonthYearPicker(selectedDate: $selectedDate, isPresented: $showPicker)
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        RollingDateSelector(selectedDate: .constant(Date()))
        
        MonthYearFilterButton(selectedDate: .constant(Date()))
    }
    .padding()
}
