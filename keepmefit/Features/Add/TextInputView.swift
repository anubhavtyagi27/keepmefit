import SwiftUI

struct TextInputView: View {
    @State private var inputText = ""
    @State private var isProcessing = false
    @State private var parsedItems: [ParsedFoodItem] = []
    @State private var showDemoAlert = false
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        VStack(spacing: 20) {
            LiquidGlassCard {
                VStack(spacing: 16) {
                    Image(systemName: "text.alignleft")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                    
                    Text("Quick Text Input")
                        .font(.title3.bold())
                    
                    Text("Describe what you ate in natural language")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("What did you eat?")
                    .font(.subheadline.weight(.medium))
                
                TextEditor(text: $inputText)
                    .focused($isInputFocused)
                    .frame(height: 100)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
                
                Text("Example: \"2 parathas with curd and pickle for breakfast\"")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            
            Button {
                processInput()
            } label: {
                HStack {
                    if isProcessing {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "sparkles")
                    }
                    Text(isProcessing ? "Processing..." : "Analyze")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(inputText.isEmpty ? AnyShapeStyle(Color.gray) : AnyShapeStyle(Color.green.gradient))
                )
            }
            .disabled(inputText.isEmpty || isProcessing)
            .buttonStyle(BouncyButton())
            
            if !parsedItems.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Detected Items")
                            .font(.headline)

                        Spacer()

                        Text("Demo Mode")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.orange.opacity(0.15)))
                    }

                    HStack {
                        Spacer()
                        Text("\(totalCalories) kcal total")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    }

                    ForEach(parsedItems) { item in
                        ParsedFoodRow(item: item)
                    }

                    LiquidGlassButton("Add All to Log", icon: "plus.circle.fill") {
                        showDemoAlert = true
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            
            Spacer()
        }
        .onTapGesture {
            isInputFocused = false
        }
        .alert("Notice", isPresented: $showDemoAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("This feature requires backend connection. Demo data shown for preview.")
        }
    }
    
    private var totalCalories: Int {
        parsedItems.reduce(0) { $0 + $1.calories }
    }
    
    private func processInput() {
        guard !inputText.isEmpty else { return }
        
        isInputFocused = false
        isProcessing = true
        parsedItems = []
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            parsedItems = [
                ParsedFoodItem(name: "Paratha", quantity: 2, unit: "pieces", calories: 520),
                ParsedFoodItem(name: "Curd", quantity: 1, unit: "bowl", calories: 98),
                ParsedFoodItem(name: "Pickle", quantity: 1, unit: "tbsp", calories: 15)
            ]
            isProcessing = false
        }
    }
}

#Preview {
    TextInputView()
}
