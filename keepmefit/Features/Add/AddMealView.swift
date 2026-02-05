import SwiftUI
import AVFoundation

struct AddMealView: View {
    @State private var selectedMethod: AddMethod = .photo

    enum AddMethod: String, CaseIterable {
        case photo = "Snap"
        case voice = "Voice"
        case barcode = "Barcode"
        case text = "Text"
        case list = "List"

        var icon: String {
            switch self {
            case .photo: return "camera.fill"
            case .voice: return "waveform"
            case .barcode: return "barcode.viewfinder"
            case .text: return "text.alignleft"
            case .list: return "list.bullet"
            }
        }

        var description: String {
            switch self {
            case .photo: return "Take a photo of your meal"
            case .voice: return "Describe what you ate"
            case .barcode: return "Scan packaged food"
            case .text: return "Type a quick description"
            case .list: return "Select from food list"
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                methodSelector

                selectedMethodView
                    .frame(maxHeight: .infinity)
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.green.opacity(0.1), Color.blue.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationTitle("Add Meal")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var methodSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(AddMethod.allCases, id: \.self) { method in
                    MethodButton(
                        method: method,
                        isSelected: selectedMethod == method
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedMethod = method
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }

    @ViewBuilder
    private var selectedMethodView: some View {
        switch selectedMethod {
        case .photo:
            PhotoCaptureView()
        case .voice:
            VoiceInputView()
        case .barcode:
            BarcodeScannerView()
        case .text:
            TextInputView()
        case .list:
            FoodListView()
        }
    }
}

struct MethodButton: View {
    let method: AddMealView.AddMethod
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: method.icon)
                    .font(.title2)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.green : Color.gray.opacity(0.1))
                    )
                    .foregroundStyle(isSelected ? .white : .primary)

                Text(method.rawValue)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
        }
        .buttonStyle(.plain)
    }
}

struct PhotoCaptureView: View {
    @State private var capturedImage: UIImage?
    @State private var isAnalyzing = false
    @State private var showCamera = false
    @State private var analysisResult: FoodAnalysis?
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var cameraAvailable = false

    var body: some View {
        VStack(spacing: 20) {
            if let image = capturedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 300)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )

                if isAnalyzing {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Analyzing your meal...")
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                } else if let result = analysisResult {
                    HStack {
                        Spacer()
                        Text("Demo Mode")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(.orange.opacity(0.15)))
                    }

                    FoodAnalysisCard(analysis: result)
                }

                HStack(spacing: 16) {
                    LiquidGlassButton("Retake", icon: "arrow.clockwise") {
                        capturedImage = nil
                        analysisResult = nil
                    }

                    if analysisResult != nil {
                        LiquidGlassButton("Add to Log", icon: "plus.circle.fill") {
                            showError = true
                            errorMessage = "This feature requires backend connection. Demo data shown for preview."
                        }
                    }
                }
            } else if !cameraAvailable {
                // Camera not available (e.g., simulator)
                LiquidGlassCard {
                    VStack(spacing: 20) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.orange)

                        Text("Camera Unavailable")
                            .font(.title2.bold())

                        Text("Camera is not available on this device. This feature works on physical devices with a camera.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button {
                            // Use demo image
                            useDemoImage()
                        } label: {
                            Label("Use Demo Image", systemImage: "photo")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.green.gradient)
                                .cornerRadius(12)
                        }
                    }
                    .padding(.vertical, 20)
                }
            } else {
                LiquidGlassCard {
                    VStack(spacing: 20) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.green)

                        Text("Snap & Track")
                            .font(.title2.bold())

                        Text("Take a photo of your meal and AI will identify the food and estimate calories")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button {
                            showCamera = true
                        } label: {
                            Label("Open Camera", systemImage: "camera")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.green.gradient)
                                .cornerRadius(12)
                        }
                    }
                    .padding(.vertical, 20)
                }
            }

            Spacer()
        }
        .onAppear {
            checkCameraAvailability()
        }
        .sheet(isPresented: $showCamera) {
            CameraView(capturedImage: $capturedImage)
        }
        .onChange(of: capturedImage) { _, newImage in
            if newImage != nil {
                analyzeImage()
            }
        }
        .alert("Notice", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private func checkCameraAvailability() {
        #if targetEnvironment(simulator)
        cameraAvailable = false
        #else
        cameraAvailable = UIImagePickerController.isSourceTypeAvailable(.camera)
        #endif
    }

    private func useDemoImage() {
        // Create a simple placeholder image
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300))
        capturedImage = renderer.image { context in
            UIColor.systemGray5.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 400, height: 300))

            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.alignment = .center

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .medium),
                .foregroundColor: UIColor.systemGray,
                .paragraphStyle: paragraphStyle
            ]

            let string = "Demo Food Image"
            string.draw(with: CGRect(x: 0, y: 130, width: 400, height: 40), options: .usesLineFragmentOrigin, attributes: attrs, context: nil)
        }
    }

    private func analyzeImage() {
        isAnalyzing = true
        // Simulate API call with demo data
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            analysisResult = FoodAnalysis(
                name: "Dal Makhani with Rice",
                nameHindi: "दाल मखनी और चावल",
                calories: 450,
                protein: 15,
                carbs: 60,
                fat: 18,
                confidence: "high"
            )
            isAnalyzing = false
        }
    }
}

struct FoodAnalysisCard: View {
    let analysis: FoodAnalysis

    var body: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(analysis.name)
                            .font(.headline)
                        if let hindi = analysis.nameHindi {
                            Text(hindi)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    ConfidenceBadge(level: analysis.confidence)
                }

                Divider()

                HStack(spacing: 20) {
                    NutrientPill(label: "Cal", value: "\(analysis.calories)", color: .orange)
                    NutrientPill(label: "P", value: "\(Int(analysis.protein))g", color: .blue)
                    NutrientPill(label: "C", value: "\(Int(analysis.carbs))g", color: .green)
                    NutrientPill(label: "F", value: "\(Int(analysis.fat))g", color: .purple)
                }
            }
        }
    }
}

struct ConfidenceBadge: View {
    let level: String

    private var color: Color {
        switch level {
        case "high": return .green
        case "medium": return .yellow
        default: return .red
        }
    }

    var body: some View {
        Text(level.capitalized)
            .font(.caption.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(color.opacity(0.15))
            )
    }
}

struct NutrientPill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
}

struct CameraView: UIViewControllerRepresentable {
    @Binding var capturedImage: UIImage?
    @Environment(\.dismiss) var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraView

        init(_ parent: CameraView) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.capturedImage = image
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    AddMealView()
        .environmentObject(MealStore())
}
