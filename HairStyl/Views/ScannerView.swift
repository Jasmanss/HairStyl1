import SwiftUI
import AVFoundation
import CoreHaptics
import Photos
import UIKit
import Foundation

// MARK: - Array Extension for Safe Access
extension Array {
    subscript(safe index: Int) -> Element? {
        return index >= 0 && index < count ? self[index] : nil
    }
}

// MARK: - Scanner View
struct ScannerView: View {
    @Binding var isPresented: Bool
    @State private var selectedScanType: ScanType = .hair
    @State private var showCameraView = false
    @State private var showPaywall = false
    
    enum ScanType: String, CaseIterable {
        case hair = "Hair"
        case eyebrow = "Eyebrow"
        case beard = "Beard"
        
        var requiredImages: Int {
            switch self {
            case .hair: return 4
            case .eyebrow: return 1
            case .beard: return 2
            }
        }
        
        var scanViews: [(type: String, instruction: String, imageFemale: String, imageMale: String)] {
            switch self {
            case .hair:
                return [
                    (type: "Front view", instruction: "Pull hair back. Show your full front hairline.", imageFemale: "frontviewgirl", imageMale: "frontview"),
                    (type: "Side view", instruction: "Turn to the side. Show your hairline and temple.", imageFemale: "sideviewgirl", imageMale: "sideview"),
                    (type: "Back view", instruction: "Show the back of your head. Make sure the lower hairline is visible.", imageFemale: "backviewgirl", imageMale: "backview"),
                    (type: "Top view (Crown)", instruction: "Tilt your head down. Show the top so the scalp is visible.", imageFemale: "topviewgirl", imageMale: "crownview")
                ]
            case .eyebrow:
                return [
                    (type: "Eyebrow view", instruction: "Look directly at camera. Show both eyebrows clearly.", imageFemale: "eyebrowview_female", imageMale: "eyebrowview_male")
                ]
            case .beard:
                return [
                    (type: "Front view", instruction: "Look directly at camera. Show your full beard/facial hair.", imageFemale: "frontbeardview", imageMale: "frontbeardview"),
                    (type: "Side view", instruction: "Turn to the side. Show your beard profile.", imageFemale: "sidebeardview", imageMale: "sidebeardview")
                ]
            }
        }
        
        var description: String {
            switch self {
            case .hair:
                return "Complete hair analysis with 4 detailed scans"
            case .eyebrow:
                return "Eyebrow shape and density analysis"
            case .beard:
                return "Beard coverage and growth pattern analysis"
            }
        }
        
        var icon: String {
            switch self {
            case .hair:
                return "person.crop.circle"
            case .eyebrow:
                return "eye"
            case .beard:
                return "person.crop.circle.badge.checkmark"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.white.edgesIgnoringSafeArea(.all)
                
                VStack(spacing: 0) {
                    // Header
                    VStack(spacing: 16) {
                        Text("Choose Analysis Type")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                        
                        Text("Select the type of analysis you'd like to perform")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    .padding(.horizontal, 20)
                    
                    // Scan type selection
                    VStack(spacing: 16) {
                        ForEach(ScanType.allCases, id: \.self) { scanType in
                            ScanTypeCard(
                                scanType: scanType,
                                isSelected: selectedScanType == scanType
                            ) {
                                selectedScanType = scanType
                                triggerSelectionHaptic()
                            }
                        }
                    }
                    .padding(.top, 40)
                    .padding(.horizontal, 20)
                    
                    Spacer()
                    
                    // Start scan button
                    VStack(spacing: 16) {
                        Button(action: {
                            triggerButtonHaptic()
                            startScan()
                        }) {
                            HStack(spacing: 12) {
                                Image(systemName: selectedScanType.icon)
                                    .font(.system(size: 20, weight: .semibold))
                                
                                Text("Start \(selectedScanType.rawValue) Analysis")
                                    .font(.system(size: 18, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.black)
                            .cornerRadius(28)
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                        }
                        .padding(.horizontal, 24)
                        
                        Text("\(selectedScanType.requiredImages) photo\(selectedScanType.requiredImages > 1 ? "s" : "") required")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    .padding(.bottom, 40)
                }
                
                if showPaywall {
                    PaywallView()
                        .transition(.identity)
                        .zIndex(10)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .foregroundColor(.black)
                }
            }
        }
        .fullScreenCover(isPresented: $showCameraView) {
            ScanCameraView(
                scanType: selectedScanType,
                onComplete: { images in
                    handleScanCompletion(images: images)
                },
                onCancel: {
                    showCameraView = false
                }
            )
        }
    }
    
    private func startScan() {
        showCameraView = true
    }
    
    private func handleScanCompletion(images: [UIImage]) {
        showCameraView = false
        
        guard !images.isEmpty else {
            print("❌ No images captured")
            return
        }
        
        print("✅ Scan completed with \(images.count) images for \(selectedScanType.rawValue)")
        
        // Show paywall immediately
        showPaywall = true
        
        // Start analysis based on scan type
        Task {
            do {
                switch selectedScanType {
                case .hair:
                    await AnalysisService.shared.analyzeHairImages(images)
                    
                    // Wait for analysis to complete
                    while !AnalysisService.shared.isAnalysisComplete {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                    }
                    
                    // Post notification to redirect to hair results
                    await MainActor.run {
                        NotificationCenter.default.post(name: NSNotification.Name("RedirectToHairResults"), object: nil)
                    }
                    
                case .eyebrow:
                    await AnalysisService.shared.analyzeEyebrowImages(images)
                    
                    // Wait for analysis to complete
                    while !AnalysisService.shared.isAnalysisComplete {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                    }
                    
                    // Post notification to redirect to eyebrow results
                    await MainActor.run {
                        NotificationCenter.default.post(name: NSNotification.Name("RedirectToEyebrowResults"), object: nil)
                    }
                    
                case .beard:
                    await AnalysisService.shared.analyzeBeardImages(images)
                    
                    // Wait for analysis to complete
                    while !AnalysisService.shared.isAnalysisComplete {
                        try? await Task.sleep(nanoseconds: 100_000_000)
                    }
                    
                    // Post notification to redirect to beard results
                    await MainActor.run {
                        NotificationCenter.default.post(name: NSNotification.Name("RedirectToBeardResults"), object: nil)
                    }
                }
                
                print("✅ \(selectedScanType.rawValue) analysis completed successfully")
                
                // Wait a moment to ensure everything is saved
                try? await Task.sleep(nanoseconds: 500_000_000)
                
            } catch {
                print("❌ \(selectedScanType.rawValue) analysis failed: \(error)")
                await MainActor.run {
                    showPaywall = false
                }
            }
        }
    }
    
    // MARK: - Haptic Feedback
    private func triggerSelectionHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
    
    private func triggerButtonHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Scan Type Card
struct ScanTypeCard: View {
    let scanType: ScannerView.ScanType
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.black : Color.gray.opacity(0.1))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: scanType.icon)
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(isSelected ? .white : .gray)
                }
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(scanType.rawValue)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    Text(scanType.description)
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.leading)
                    
                    Text("\(scanType.requiredImages) photo\(scanType.requiredImages > 1 ? "s" : "")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(isSelected ? .black : .gray)
                }
                
                Spacer()
                
                // Selection indicator
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.black)
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.black.opacity(0.05) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isSelected ? Color.black : Color.gray.opacity(0.2), lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Scan Camera View
struct ScanCameraView: View {
    let scanType: ScannerView.ScanType
    let onComplete: ([UIImage]) -> Void
    let onCancel: () -> Void
    
    @State private var currentViewIndex = 0
    @State private var capturedImages: [UIImage?] = []
    @State private var useFrontCamera = true
    @State private var cameraAuthorized = false
    @State private var showCameraAlert = false
    @State private var isProcessing = false
    @State private var showDoneMessage = false
    @State private var isReviewingImage = false
    @State private var showCompleteButton = false
    @State private var showImagePicker = false
    @State private var photoLibraryAuthorized = false
    @State private var showPhotoLibraryAlert = false
    @State private var isNavigating = false
    @StateObject private var cameraManager = EnhancedCameraManager()
    
    @StateObject private var userDataManager = UserDataManager.shared
    @StateObject private var scanHistoryService = ScanHistoryService.shared
    
    private var gender: String {
        return userDataManager.userData?.gender ?? "Male"
    }
    
    private var scanViews: [(type: String, instruction: String, imageFemale: String, imageMale: String)] {
        return scanType.scanViews
    }
    
    private var currentScanType: String {
        guard currentViewIndex < scanViews.count else { return "Unknown" }
        return scanViews[currentViewIndex].type
    }
    
    private var currentInstructions: String {
        guard currentViewIndex < scanViews.count else { return "" }
        return scanViews[currentViewIndex].instruction
    }
    
    private var currentReferenceImage: String {
        guard currentViewIndex < scanViews.count else { return "" }
        return gender == "Female" ? scanViews[currentViewIndex].imageFemale : scanViews[currentViewIndex].imageMale
    }
    
    private let cameraSize: CGFloat = UIScreen.main.bounds.width - 40
    private let referenceImageSize: CGFloat = 70
    
    var body: some View {
        ZStack {
            Color.white.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button("Cancel") {
                        onCancel()
                    }
                    .foregroundColor(.black)
                    
                    Spacer()
                    
                    Text("\(scanType.rawValue) Analysis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    Spacer()
                    
                    Text("\(currentViewIndex + 1)/\(scanViews.count)")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 20)
                .padding(.top, 50)
                .padding(.bottom, 20)
                
                // Instructions
                VStack(spacing: 8) {
                    Text(currentScanType)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Text(currentInstructions)
                        .font(.system(size: 15))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .padding(.bottom, 20)
                
                // Camera Preview Area
                ZStack(alignment: .topTrailing) {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(Color.white)
                        .frame(width: cameraSize, height: cameraSize)
                        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)
                    
                    // Swipe gesture for navigation
                    Color.clear
                        .frame(width: cameraSize, height: cameraSize)
                        .gesture(
                            DragGesture()
                                .onEnded { value in
                                    handleSwipeGesture(value)
                                }
                        )
                    
                    if let currentImage = capturedImages[safe: currentViewIndex], let image = currentImage {
                        // Show captured image
                                            Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: cameraSize, height: cameraSize)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .overlay(
                            // Retake overlay
                            ZStack {
                                Color.black.opacity(0.3)
                                VStack {
                                    Image(systemName: "camera.rotate")
                                        .font(.system(size: 30))
                                        .foregroundColor(.white)
                                    Text("Tap to retake")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.white)
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                            .onTapGesture {
                                retakeCurrentImage()
                            }
                        )
                    } else if cameraAuthorized {
                        // Show camera preview
                        EnhancedCameraPreviewView(
                            cameraManager: cameraManager,
                            useFrontCamera: useFrontCamera,
                            isActive: true
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .frame(width: cameraSize, height: cameraSize)
                        .id("camera-\(cameraAuthorized)-\(useFrontCamera)-\(currentViewIndex)")
                    } else {
                        // Show placeholder
                        Color.gray.opacity(0.1)
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                            .frame(width: cameraSize, height: cameraSize)
                            .overlay(
                                VStack {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 40))
                                        .foregroundColor(.gray)
                                    Text("Camera access required")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.gray)
                                        .padding(.top, 8)
                                }
                            )
                    }
                    
                    // Reference image - only show if image exists
                    if !currentReferenceImage.isEmpty,
                       UIImage(named: currentReferenceImage) != nil {
                        Image(currentReferenceImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: referenceImageSize, height: referenceImageSize)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .padding(12)
                    }
                }
                
                // Status Messages
                VStack(spacing: 8) {
                    // Retake button
                    if isReviewingImage && capturedImages[safe: currentViewIndex] != nil {
                        Button(action: {
                            retakeCurrentImage()
                        }) {
                            Text("Retake")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Color.red)
                                .cornerRadius(10)
                        }
                        .padding(.top, 10)
                    }
                    
                    // Done message
                    if showDoneMessage {
                        HStack {
                            Text("✅ Done")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.green)
                        }
                        .padding(.top, 8)
                    }
                    
                    // Processing indicator
                    if isProcessing {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Capturing...")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                        }
                        .padding(.top, 8)
                    }
                }
                
                // Progress indicators
                if hasAnyImages {
                    VStack(spacing: 12) {
                        Text("Tap to review your scans")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                        
                        HStack(spacing: 16) {
                            ForEach(0..<scanViews.count, id: \.self) { index in
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.3)) {
                                        currentViewIndex = index
                                        isReviewingImage = capturedImages[safe: index] != nil
                                    }
                                }) {
                                    VStack(spacing: 4) {
                                        ZStack {
                                            Circle()
                                                .fill(capturedImages[safe: index] != nil ? Color.green : Color.gray.opacity(0.3))
                                                .frame(width: 12, height: 12)
                                            
                                            if capturedImages[safe: index] != nil {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 8, weight: .bold))
                                                    .foregroundColor(.white)
                                            }
                                        }
                                        
                                        Text(scanViews[index].type.components(separatedBy: " ").first ?? "")
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundColor(index == currentViewIndex ? .black : .gray)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.top, 16)
                }
                
                Spacer()
                
                // Complete button (when all images captured)
                if allImagesCompleted && showCompleteButton {
                    VStack {
                        Button(action: {
                            completeCapture()
                        }) {
                            Text("Continue to Analysis")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.black)
                                .cornerRadius(28)
                                .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 20)
                    }
                }
                
                // Bottom Controls (when not all images completed)
                if !allImagesCompleted {
                    HStack {
                        Button(action: {
                            requestPhotoLibraryPermission()
                        }) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 28, weight: .regular))
                                .foregroundColor(.black)
                                .padding(18)
                                .background(Color.black.opacity(0.07))
                                .clipShape(Circle())
                        }
                        .disabled(isProcessing)
                        
                        Spacer()
                        
                        Button(action: {
                            if !isProcessing && capturedImages[safe: currentViewIndex] == nil {
                                capturePhoto()
                            }
                        }) {
                            ZStack {
                                Circle()
                                    .stroke(isProcessing ? Color.gray : Color.black, lineWidth: 4)
                                    .frame(width: 80, height: 80)
                                Circle()
                                    .fill(isProcessing ? Color.gray : Color.black)
                                    .frame(width: 68, height: 68)
                                
                                if isProcessing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                } else {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 60, height: 60)
                                }
                            }
                        }
                        .disabled(isProcessing || capturedImages[safe: currentViewIndex] != nil)
                        
                        Spacer()
                        
                        Button(action: {
                            toggleCamera()
                        }) {
                            Image(systemName: "arrow.triangle.2.circlepath.camera")
                                .font(.system(size: 28, weight: .regular))
                                .foregroundColor(.black)
                                .padding(18)
                                .background(Color.black.opacity(0.07))
                                .clipShape(Circle())
                        }
                        .disabled(isProcessing)
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            initializeCapture()
        }
        .onChange(of: allImagesCompleted) { completed in
            if completed {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showCompleteButton = true
                    }
                }
            }
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .sheet(isPresented: $showImagePicker) {
                                ImagePickerView(image: Binding(
                        get: { nil },
                        set: { (newImage: UIImage?) in
                            if let image = newImage {
                                DispatchQueue.main.async {
                                    // Invert the image from photo library
                                    let invertedImage = self.invertImage(image)
                                    self.handleImageCaptured(image: invertedImage)
                                }
                            }
                        }
                    ))
        }
        .alert("Photo Library Permission Required", isPresented: $showPhotoLibraryAlert) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable photo library access in Settings to select photos.")
        }
        .alert("Camera Permission Required", isPresented: $showCameraAlert) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Please enable camera access in Settings to take photos.")
        }
    }
    
    // MARK: - Computed Properties
    private var hasAnyImages: Bool {
        capturedImages.contains { $0 != nil }
    }
    
    private var allImagesCompleted: Bool {
        capturedImages.count == scanType.requiredImages && capturedImages.allSatisfy { $0 != nil }
    }
    
    // MARK: - Methods
    private func initializeCapture() {
        // Initialize captured images array
        capturedImages = Array(repeating: nil, count: scanType.requiredImages)
        
        // Load user data
        Task {
            await userDataManager.loadUserData()
        }
        
        // Request camera permission
        Task {
            await requestCameraPermissionOnAppear()
        }
    }
    
    @MainActor
    private func requestCameraPermissionOnAppear() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        
        switch status {
        case .authorized:
            self.cameraAuthorized = true
            self.cameraManager.startSession(useFrontCamera: useFrontCamera)
        case .denied, .restricted:
            self.cameraAuthorized = false
            self.showCameraAlert = true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            self.cameraAuthorized = granted
            if granted {
                self.cameraManager.startSession(useFrontCamera: useFrontCamera)
            } else {
                self.showCameraAlert = true
            }
        @unknown default:
            self.cameraAuthorized = false
            self.showCameraAlert = true
        }
        
        await checkPhotoLibraryPermission()
    }
    
    @MainActor
    private func checkPhotoLibraryPermission() async {
        let status = PHPhotoLibrary.authorizationStatus()
        
        switch status {
        case .authorized, .limited:
            self.photoLibraryAuthorized = true
        case .denied, .restricted:
            self.photoLibraryAuthorized = false
        case .notDetermined:
            break
        @unknown default:
            self.photoLibraryAuthorized = false
        }
    }
    
    private func handleImageCaptured(image: UIImage) {
        Task { @MainActor in
            print("📸 Image captured for \(scanType.rawValue) view \(currentViewIndex)")
            
            // Mirror front camera images
            let finalImage = useFrontCamera ? mirrorImage(image) : image
            
            // Update UI state
            withAnimation(.easeInOut(duration: 0.3)) {
                capturedImages[currentViewIndex] = finalImage
                isProcessing = false
                showDoneMessage = true
            }
            
            // Start upload in background
            Task {
                await uploadCurrentScan(image: finalImage)
            }
            
            // Show success message briefly and handle navigation
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
            
            withAnimation(.easeOut(duration: 0.3)) {
                showDoneMessage = false
                
                // Auto-navigate to next empty scan if not all completed
                if !allImagesCompleted {
                    navigateToNextEmptyScan()
                } else {
                    isReviewingImage = true
                    showCompleteButton = true
                }
            }
        }
    }
    
    private func uploadCurrentScan(image: UIImage) async {
        let scanTypeName = getScanTypeName(for: currentViewIndex)
        
        do {
            print("📤 Starting upload for \(scanTypeName) scan...")
            try await SupabaseAuthService.shared.uploadScan(image: image, scanType: scanTypeName)
            print("✅ Uploaded \(scanTypeName) scan")
            
            // Add to scan history
            let scanItem = ScanHistoryItem(
                id: UUID().uuidString,
                scanType: scanTypeName,
                imageURL: "",
                createdAt: Date()
            )
            ScanHistoryService.shared.addScanToHistory(scanItem)
            
        } catch {
            print("❌ Failed to upload \(scanTypeName) scan: \(error)")
        }
    }
    
    // MARK: - Core Camera Functions
    private func capturePhoto() {
        guard !isProcessing else {
            print("📸 Already processing, ignoring capture request")
            return
        }
        
        guard cameraManager.isSessionRunning else {
            print("📸 Camera session not running, restarting...")
            cameraManager.startSession(useFrontCamera: useFrontCamera)
            return
        }
        
        print("📸 Capturing photo for view \(currentViewIndex)")
        isProcessing = true
        
        // Set capture callback
        cameraManager.onCapture = { image in
            Task { @MainActor in
                print("📸 Processing captured image")
                handleImageCaptured(image: image)
            }
        }
        
        // Attempt to capture
        Task {
            do {
                print("📸 Initiating photo capture")
                await cameraManager.capturePhoto()
            } catch {
                print("📸 Failed to capture photo: \(error)")
                await MainActor.run {
                    isProcessing = false
                }
            }
        }
    }
    
    private func retakeCurrentImage() {
        Task { @MainActor in
            print("📸 Retaking photo for view \(currentViewIndex)")
            
            // First set showCompleteButton to false to ensure controls appear
            withAnimation(.easeInOut(duration: 0.3)) {
                showCompleteButton = false
            }
            
            // Then clear the image and reset processing state
            withAnimation(.easeInOut(duration: 0.3)) {
                capturedImages[currentViewIndex] = nil
                isReviewingImage = false
                isProcessing = false
            }
            
            // Restart camera if needed
            if !cameraManager.isSessionRunning {
                print("📸 Restarting camera session for retake")
                cameraManager.startSession(useFrontCamera: useFrontCamera)
            }
        }
    }
    
    private func toggleCamera() {
        Task { @MainActor in
            guard !isProcessing else {
                print("📸 Cannot toggle camera while processing")
                return
            }
            
            guard cameraManager.isSessionRunning else {
                print("📸 Camera session not running, restarting...")
                cameraManager.startSession(useFrontCamera: !useFrontCamera)
                useFrontCamera.toggle()
                return
            }
            
            print("📸 Toggling camera to \(!useFrontCamera ? "front" : "back")")
            useFrontCamera.toggle()
            cameraManager.switchCamera(useFrontCamera: useFrontCamera)
        }
    }
    
    private func navigateToNextEmptyScan() {
        guard !isNavigating else { return }
        
        // Find next empty slot
        for index in 0..<capturedImages.count {
            if capturedImages[index] == nil {
                withAnimation(.easeInOut(duration: 0.3)) {
                    currentViewIndex = index
                }
                triggerNavigationHaptic()
                return
            }
        }
    }
    
    private func handleSwipeGesture(_ value: DragGesture.Value) {
        let threshold: CGFloat = 50
        if value.translation.width > threshold && currentViewIndex > 0 {
            navigateToIndex(currentViewIndex - 1)
        } else if value.translation.width < -threshold && currentViewIndex < scanViews.count - 1 {
            navigateToIndex(currentViewIndex + 1)
        }
    }
    
    private func navigateToIndex(_ index: Int) {
        guard index >= 0 && index < scanViews.count && !isNavigating else { return }
        
        withAnimation(.easeInOut(duration: 0.3)) {
            currentViewIndex = index
        }
        triggerNavigationHaptic()
    }
    
    private func triggerNavigationHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    private func completeCapture() {
        let validImages = capturedImages.compactMap { $0 }
        onComplete(validImages)
    }
    
    private func requestPhotoLibraryPermission() {
        let status = PHPhotoLibrary.authorizationStatus()
        
        func showPicker() {
            DispatchQueue.main.async {
                self.photoLibraryAuthorized = true
                withAnimation {
                    self.showImagePicker = true
                }
            }
        }
        
        func showDeniedAlert() {
            DispatchQueue.main.async {
                self.photoLibraryAuthorized = false
                withAnimation {
                    self.showPhotoLibraryAlert = true
                }
            }
        }
        
        switch status {
        case .authorized:
            showPicker()
            
        case .limited:
            // Allow limited access but show a message
            DispatchQueue.main.async {
                self.photoLibraryAuthorized = true
                // Show limited access message
                let alert = UIAlertController(
                    title: "Limited Photo Access",
                    message: "You've granted limited access to your photos. You can change this in Settings to access all photos.",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "Continue", style: .default) { _ in
                    showPicker()
                })
                alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                })
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let viewController = windowScene.windows.first?.rootViewController {
                    viewController.present(alert, animated: true)
                }
            }
            
        case .denied, .restricted:
            showDeniedAlert()
            
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization { newStatus in
                switch newStatus {
                case .authorized, .limited:
                    showPicker()
                default:
                    showDeniedAlert()
                }
            }
            
        @unknown default:
            showDeniedAlert()
        }
    }
    
    private func getScanTypeName(for index: Int) -> String {
        guard index < scanViews.count else { return "unknown" }
        let viewType = scanViews[index].type.lowercased()
        return "\(scanType.rawValue.lowercased())_\(viewType.replacingOccurrences(of: " ", with: "_"))"
    }
    
    private func mirrorImage(_ image: UIImage) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: .leftMirrored)
    }
    
    private func invertImage(_ image: UIImage) -> UIImage {
        let context = CIContext(options: nil)
        guard let currentFilter = CIFilter(name: "CIColorInvert"),
              let ciImage = CIImage(image: image) else { return image }
        
        currentFilter.setValue(ciImage, forKey: kCIInputImageKey)
        guard let output = currentFilter.outputImage,
              let cgImage = context.createCGImage(output, from: output.extent) else { return image }
        
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }
}
