import SwiftUI
import AVFoundation

struct BarcodeScannerView: View {
    @State private var scannedCode: String?
    @State private var isScanning = true
    @State private var productInfo: BarcodeProduct?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var cameraAvailable = false
    @State private var showDemoAlert = false

    var body: some View {
        VStack(spacing: 20) {
            if !cameraAvailable {
                // Camera not available (simulator)
                LiquidGlassCard {
                    VStack(spacing: 20) {
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 60))
                            .foregroundStyle(.orange)

                        Text("Camera Unavailable")
                            .font(.title2.bold())

                        Text("Barcode scanning requires a camera. This feature works on physical devices.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        Button {
                            // Use demo barcode
                            useDemoBarcode()
                        } label: {
                            Label("Try Demo Scan", systemImage: "barcode")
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
            } else if isScanning && productInfo == nil {
                BarcodeScannerPreview(scannedCode: $scannedCode)
                    .frame(height: 300)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.green, lineWidth: 2)
                    )
                    .overlay(
                        ScannerOverlay()
                    )

                Text("Point camera at barcode")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if isLoading {
                LiquidGlassCard {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Looking up product...")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical)
                }
            }

            if let error = errorMessage {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)

                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        LiquidGlassButton("Scan Again") {
                            resetScanner()
                        }
                    }
                    .padding(.vertical)
                }
            }

            if let product = productInfo {
                HStack {
                    Spacer()
                    Text("Demo Mode")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.orange.opacity(0.15)))
                }

                ProductInfoCard(product: product)

                HStack(spacing: 16) {
                    LiquidGlassButton("Scan Another") {
                        resetScanner()
                    }

                    LiquidGlassButton("Add to Log", icon: "plus.circle.fill") {
                        showDemoAlert = true
                    }
                }
            }

            Spacer()
        }
        .onAppear {
            checkCameraAvailability()
        }
        .onChange(of: scannedCode) { _, newCode in
            if let code = newCode {
                lookupBarcode(code)
            }
        }
        .alert("Notice", isPresented: $showDemoAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("This feature requires backend connection. Demo data shown for preview.")
        }
    }

    private func checkCameraAvailability() {
        #if targetEnvironment(simulator)
        cameraAvailable = false
        #else
        cameraAvailable = AVCaptureDevice.default(for: .video) != nil
        #endif
    }

    private func useDemoBarcode() {
        lookupBarcode("8901234567890")
    }

    private func lookupBarcode(_ code: String) {
        isScanning = false
        isLoading = true
        errorMessage = nil

        // Simulate API call with demo data
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            isLoading = false

            // Always return demo product in demo mode
            productInfo = BarcodeProduct(
                barcode: code,
                name: "Britannia Good Day Cookies",
                brand: "Britannia",
                servingSize: "4 pieces (28g)",
                calories: 140,
                protein: 2,
                carbs: 18,
                fat: 7,
                fiber: 0.5
            )
        }
    }

    private func resetScanner() {
        scannedCode = nil
        productInfo = nil
        errorMessage = nil
        isScanning = true
    }
}

struct ProductInfoCard: View {
    let product: BarcodeProduct

    var body: some View {
        LiquidGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(product.name)
                            .font(.headline)
                        if let brand = product.brand {
                            Text(brand)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.title2)
                }

                Divider()

                HStack {
                    Text("Serving: \(product.servingSize)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("Barcode: \(product.barcode)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                HStack(spacing: 16) {
                    NutrientPill(label: "Cal", value: "\(product.calories)", color: .orange)
                    NutrientPill(label: "P", value: "\(Int(product.protein))g", color: .blue)
                    NutrientPill(label: "C", value: "\(Int(product.carbs))g", color: .green)
                    NutrientPill(label: "F", value: "\(Int(product.fat))g", color: .purple)
                }
            }
        }
    }
}

struct ScannerOverlay: View {
    @State private var isAnimating = false

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height) * 0.7

            ZStack {
                Color.black.opacity(0.3)
                    .mask(
                        Rectangle()
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .frame(width: size, height: size)
                                    .blendMode(.destinationOut)
                            )
                    )

                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.green, lineWidth: 3)
                    .frame(width: size, height: size)

                Rectangle()
                    .fill(Color.green.opacity(0.5))
                    .frame(width: size - 20, height: 2)
                    .offset(y: isAnimating ? size/2 - 20 : -size/2 + 20)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2).repeatForever()) {
                isAnimating = true
            }
        }
    }
}

struct BarcodeScannerPreview: UIViewRepresentable {
    @Binding var scannedCode: String?

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black

        guard let device = AVCaptureDevice.default(for: .video) else { return view }
        guard let input = try? AVCaptureDeviceInput(device: device) else { return view }

        let session = AVCaptureSession()
        session.addInput(input)

        let output = AVCaptureMetadataOutput()
        session.addOutput(output)
        output.setMetadataObjectsDelegate(context.coordinator, queue: .main)
        output.metadataObjectTypes = [.ean8, .ean13, .upce, .code128, .code39]

        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)

        context.coordinator.previewLayer = previewLayer

        DispatchQueue.global(qos: .userInitiated).async {
            session.startRunning()
        }

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.previewLayer?.frame = uiView.bounds
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, AVCaptureMetadataOutputObjectsDelegate {
        let parent: BarcodeScannerPreview
        var previewLayer: AVCaptureVideoPreviewLayer?

        init(_ parent: BarcodeScannerPreview) {
            self.parent = parent
        }

        func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
            guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let code = object.stringValue else { return }

            AudioServicesPlaySystemSound(SystemSoundID(kSystemSoundID_Vibrate))
            parent.scannedCode = code
        }
    }
}

#Preview {
    BarcodeScannerView()
}
