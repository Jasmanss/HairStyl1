import SwiftUI
import AVFoundation
import CoreHaptics
import Photos
import Foundation
import UIKit

// MARK: - Enhanced First Scan View with Improved Camera Management
struct FirstScanView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var useFrontCamera = true
    @State private var showImagePicker = false
    @State private var showPhotoLibraryAlert = false
    @State private var photoLibraryAuthorized = false
    @State private var cameraAuthorized = false
    @State private var showCameraAlert = false
    @State private var isCapturing = false
    @State private var currentViewIndex = 0
    @State private var capturedImages: [UIImage?] = [nil, nil, nil, nil]
    @State private var isProcessing = false
    @State private var showCaptureSuccess = false
    @State private var showPaywall = false
    @State private var isNavigating = false
    @State private var isAllScansCompleted = false
    
    // Camera management
    @StateObject private var cameraManager = EnhancedCameraManager()
    
    let gender: String
    
    // Scan views data - ordered correctly: Front, Side, Back, Top
    private let scanViews = [
        (type: "Front view", instruction: "Pull hair back. Show your full front hairline.", imageFemale: "frontviewgirl", imageMale: "frontview"),
        (type: "Side view", instruction: "Turn to the side. Show your hairline and temple.", imageFemale: "sideviewgirl", imageMale: "sideview"),
        (type: "Back view", instruction: "Show the back of your head. Make sure the lower hairline is visible.", imageFemale: "backviewgirl", imageMale: "backview"),
        (type: "Top view (Crown)", instruction: "Tilt your head down. Show the top so the scalp is visible.", imageFemale: "topviewgirl", imageMale: "crownview")
    ]
    
    // Computed properties for current view
    private var currentScanType: String {
        scanViews[currentViewIndex].type
    }
    
    private var currentInstructions: String {
        scanViews[currentViewIndex].instruction
    }
    
    private var currentReferenceImage: String {
        gender == "Female" ? scanViews[currentViewIndex].imageFemale : scanViews[currentViewIndex].imageMale
    }
    
    private let screenWidth = UIScreen.main.bounds.width
    private let cameraSize: CGFloat = UIScreen.main.bounds.width - 40
    private let referenceImageSize: CGFloat = 70
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.white.edgesIgnoringSafeArea(.all)
                
                mainScanInterface
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            initializeView()
        }
        .onDisappear {
            if !showPaywall {
                cameraManager.stopSession()
            }
        }
        .onChange(of: allImagesCompleted) { completed in
            if completed {
                handleAllScansCompleted()
            }
        }
        .fullScreenCover(isPresented: $showPaywall, onDismiss: nil) {
            PaywallView()
                .interactiveDismissDisabled()
                .navigationBarHidden(true)
        }
    }
    
    // MARK: - Main Scan Interface
    private var mainScanInterface: some View {
        VStack(spacing: 0) {
            // Header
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
            .padding(.top, 104)
            
            // Camera Preview Area with Enhanced Management
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.white)
                    .frame(width: cameraSize, height: cameraSize)
                    .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)
                
                if let currentImage = capturedImages[currentViewIndex] {
                    // Show captured image for current view with retake option
                    Image(uiImage: currentImage)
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
                    // Enhanced camera preview that stays active
                    EnhancedCameraPreviewView(
                        cameraManager: cameraManager,
                        useFrontCamera: useFrontCamera,
                        isActive: true
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .frame(width: cameraSize, height: cameraSize)
                } else {
                    // Camera permission placeholder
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
                
                // Swipe gesture for navigation
                Color.clear
                    .frame(width: cameraSize, height: cameraSize)
                    .gesture(
                        DragGesture()
                            .onEnded { value in
                                handleSwipeGesture(value)
                            }
                    )
                
                // Reference image
                Image(currentReferenceImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: referenceImageSize, height: referenceImageSize)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(12)
            }
            .padding(.top, 10)
            .transition(.asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            ))
            
            // Status Messages
            VStack(spacing: 8) {
                if isProcessing {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Processing...")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                    .padding(.top, 8)
                    .transition(.opacity.combined(with: .scale))
                }
                
                if showCaptureSuccess {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text("Photo captured!")
                            .font(.system(size: 14))
                            .foregroundColor(.green)
                    }
                    .padding(.top, 8)
                    .transition(.opacity.combined(with: .scale))
                }
            }
            
            // Image navigation slider
            if hasAnyImages {
                VStack(spacing: 12) {
                    Text("Tap to review your scans")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                    
                    HStack(spacing: 16) {
                        ForEach(0..<scanViews.count, id: \.self) { index in
                            Button(action: {
                                navigateToIndex(index)
                            }) {
                                VStack(spacing: 4) {
                                    ZStack {
                                        Circle()
                                            .fill(getStatusColor(for: index))
                                            .frame(width: 12, height: 12)
                                        
                                        if capturedImages[index] != nil {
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
                .transition(.opacity.combined(with: .scale))
            }
            
            Spacer()
            
            // Bottom Controls
            if isAllScansCompleted {
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Continue button
                    Button(action: {
                        triggerButtonHaptic()
                                                    proceedToPaywall()
                    }) {
                        HStack(spacing: 12) {
                            Text("Continue to Analysis")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.white)
                            
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 64)
                        .background(Color.black)
                        .cornerRadius(30)
                        .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .bottom)),
                    removal: .opacity.combined(with: .move(edge: .bottom))
                ))
            } else {
                // Camera Controls
                HStack {
                    // Photo library button
                    Button(action: {
                        triggerButtonHaptic()
                        Task {
                            await MainActor.run {
                                requestPhotoLibraryPermission()
                            }
                        }
                    }) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 28, weight: .regular))
                            .foregroundColor(.black)
                            .padding(18)
                            .background(Color.black.opacity(0.07))
                            .clipShape(Circle())
                    }
                    .disabled(isProcessing)
                    .sheet(isPresented: $showImagePicker) {
                        FirstScanImagePicker(image: Binding(
                            get: { capturedImages[currentViewIndex] },
                            set: { newImage in
                                if let image = newImage {
                                    handleImageCaptured(image: image)
                                }
                            }
                        ), onImageSelected: {
                            // Image handling is done in the binding setter
                        })
                    }
                    
                    Spacer()
                    
                    // Capture button
                    Button(action: {
                        if !isProcessing && capturedImages[currentViewIndex] == nil {
                            triggerCaptureHaptic()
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
                    .disabled(isProcessing || capturedImages[currentViewIndex] != nil)
                    
                    Spacer()
                    
                    // Camera toggle button
                    Button(action: {
                        triggerButtonHaptic()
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
                .padding(.top, 30)
                .padding(.bottom, 20) // Adjusted padding to move controls down
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.9)),
                    removal: .opacity.combined(with: .scale(scale: 1.1))
                ))
            }
        }
    }
    
    // MARK: - Computed Properties
    private var hasAnyImages: Bool {
        capturedImages.contains { $0 != nil }
    }
    
    private var allImagesCompleted: Bool {
        capturedImages.allSatisfy { $0 != nil }
    }
    
    // MARK: - Helper Functions
    private func getStatusColor(for index: Int) -> Color {
        if capturedImages[index] != nil {
            return .green
        }
        return .gray.opacity(0.3)
    }
    
    // MARK: - Navigation Functions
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
    
    private func navigateToNextEmptyScan() {
        for index in 0..<capturedImages.count {
            if capturedImages[index] == nil {
                navigateToIndex(index)
                return
            }
        }
    }
    
    // MARK: - Camera Control
    private func toggleCamera() {
        useFrontCamera.toggle()
        cameraManager.switchCamera(useFrontCamera: useFrontCamera)
    }
    
    private func capturePhoto() {
        guard !isProcessing else { return }
        
        print("📸 Capturing photo for view \(currentViewIndex)")
        isProcessing = true
        
        // Set capture callback
        cameraManager.onCapture = { image in
            DispatchQueue.main.async {
                handleImageCaptured(image: image)
            }
        }
        
        cameraManager.capturePhoto()
    }
    
    private func retakeCurrentImage() {
        // First set isAllScansCompleted to false to ensure controls appear
        withAnimation(.easeInOut(duration: 0.3)) {
            isAllScansCompleted = false
        }
        
        // Then clear the image and reset processing state
        withAnimation(.easeInOut(duration: 0.3)) {
            capturedImages[currentViewIndex] = nil
            isProcessing = false
        }
        
        // Restart camera if needed
        if !cameraManager.isSessionRunning {
            cameraManager.startSession(useFrontCamera: useFrontCamera)
        }
    }
    
    // MARK: - Image Handling
    private func handleImageCaptured(image: UIImage) {
        print("📸 Image captured for view \(currentViewIndex)")
        
        // Mirror front camera images
        let finalImage = useFrontCamera ? mirrorImage(image) : image
        
        withAnimation(.easeInOut(duration: 0.3)) {
            capturedImages[currentViewIndex] = finalImage
            isProcessing = false
            showCaptureSuccess = true
        }
        
        // Show success message briefly
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeOut(duration: 0.3)) {
                showCaptureSuccess = false
                
                // Auto-navigate to next empty scan if not all completed
                if !allImagesCompleted {
                    navigateToNextEmptyScan()
                }
            }
        }
        
        // Start upload in background
        Task {
            await uploadImage(finalImage, for: currentViewIndex)
        }
    }
    
    private func uploadImage(_ image: UIImage, for index: Int) {
        let scanTypes = ["Front", "Side", "Back", "Top"]
        let scanType = scanTypes[index]
        
        Task {
            do {
                print("📤 Starting upload for \(scanType) scan...")
                try await SupabaseAuthService.shared.uploadScan(image: image, scanType: scanType)
                print("✅ Upload completed for \(scanType) scan")
            } catch {
                print("❌ Upload failed for \(scanType) scan: \(error)")
            }
        }
    }
    
    private func mirrorImage(_ image: UIImage) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        let context = UIGraphicsGetCurrentContext()!
        
        context.translateBy(x: image.size.width, y: 0)
        context.scaleBy(x: -1.0, y: 1.0)
        
        image.draw(in: CGRect(origin: .zero, size: image.size))
        
        let mirroredImage = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        
        return mirroredImage
    }
    
    // MARK: - Completion Handling
    private func handleAllScansCompleted() {
        guard !showPaywall else { return }
        
        print("🎉 All scans completed and uploaded")
        
        // Add a "Continue" button to the UI
        withAnimation(.easeInOut(duration: 0.3)) {
            isAllScansCompleted = true
        }
    }
    
    private func proceedToPaywall() {
        // Show paywall with animation
        withAnimation(.easeInOut(duration: 0.5)) {
            showPaywall = true
        }
    }
    
    // MARK: - Initialization
    private func initializeView() {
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
    
    // MARK: - Haptic Feedback
    private func triggerCaptureHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    private func triggerButtonHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
    
    private func triggerNavigationHaptic() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
}

// MARK: - Enhanced Camera Manager
@MainActor
class EnhancedCameraManager: ObservableObject {
    @Published var captureSession: AVCaptureSession?
    @Published var isSessionRunning = false
    
    private var currentInput: AVCaptureDeviceInput?
    private var photoOutput: AVCapturePhotoOutput?
    private let sessionQueue = DispatchQueue(label: "enhanced.camera.session.queue", qos: .userInitiated)
    private var currentCameraPosition: AVCaptureDevice.Position = .front
    private var photoCaptureDelegate: PhotoCaptureDelegate?
    private var isCapturing = false
    private var isConfiguring = false
    
    var onCapture: ((UIImage) -> Void)?
    
    func startSession(useFrontCamera: Bool) {
        guard !isSessionRunning && !isConfiguring else {
            print("📷 Session already running or configuring")
            return
        }
        
        sessionQueue.async { [weak self] in
            self?.setupCaptureSession(useFrontCamera: useFrontCamera)
        }
    }
    
    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            if let session = self.captureSession, session.isRunning {
                session.stopRunning()
            }
            
            Task { @MainActor in
                self.isSessionRunning = false
                self.isConfiguring = false
                self.captureSession = nil
                self.photoCaptureDelegate = nil
                self.isCapturing = false
                self.currentInput = nil
                self.photoOutput = nil
            }
        }
    }
    
    func switchCamera(useFrontCamera: Bool) {
        let newPosition: AVCaptureDevice.Position = useFrontCamera ? .front : .back
        
        Task { @MainActor in
            guard newPosition != currentCameraPosition else {
                print("📷 Camera already in requested position")
                return
            }
            
            guard !isConfiguring else {
                print("📷 Camera switch ignored - configuration in progress")
                return
            }
            
            isConfiguring = true
            currentCameraPosition = newPosition
            print("📷 Starting camera switch to \(useFrontCamera ? "front" : "back")")
            
            sessionQueue.async { [weak self] in
                guard let self = self else { return }
                self.reconfigureSession(useFrontCamera: useFrontCamera)
            }
        }
    }
    
    func capturePhoto() {
        Task { @MainActor in
            guard !isCapturing && !isConfiguring else {
                print("📷 Capture ignored - already capturing or configuring")
                return
            }
            
            guard let photoOutput = self.photoOutput else {
                print("📷 Photo output not available")
                return
            }
            
            guard isSessionRunning, let session = captureSession, session.isRunning else {
                print("📷 Session not running")
                return
            }
            
            isCapturing = true
            print("📷 Starting photo capture")
            
            let settings = AVCapturePhotoSettings()
            settings.flashMode = .off
            
            print("📷 Creating photo capture delegate")
            photoCaptureDelegate = PhotoCaptureDelegate { [weak self] image in
                print("📷 Photo capture delegate callback received")
                Task { @MainActor in
                    guard let self = self else { return }
                    defer {
                        self.isCapturing = false
                        self.photoCaptureDelegate = nil
                    }
                    
                    if let image = image {
                        print("📷 Photo captured successfully - calling onCapture")
                        self.onCapture?(image)
                    } else {
                        print("📷 Failed to capture photo")
                    }
                }
            }
            
            photoOutput.capturePhoto(with: settings, delegate: photoCaptureDelegate!)
        }
    }
    
    private func setupCaptureSession(useFrontCamera: Bool) {
        guard !isConfiguring else { return }
        
        Task { @MainActor in
            self.isConfiguring = true
        }
        
        let session = AVCaptureSession()
        session.sessionPreset = .photo
        
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: useFrontCamera ? .front : .back) else {
            print("📷 Failed to get camera device")
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            
            if session.canAddInput(input) {
                session.addInput(input)
                self.currentInput = input
            } else {
                print("📷 Failed to add camera input")
                Task { @MainActor in
                    self.isConfiguring = false
                }
                return
            }
        } catch {
            print("📷 Failed to create camera input: \(error)")
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        let photoOutput = AVCapturePhotoOutput()
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            self.photoOutput = photoOutput
        } else {
            print("📷 Failed to add photo output")
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        Task { @MainActor in
            self.captureSession = session
            self.currentCameraPosition = useFrontCamera ? .front : .back
        }
        
        // Start the session
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            session.startRunning()
            
            Task { @MainActor in
                self?.isSessionRunning = true
                self?.isConfiguring = false
                print("✅ Enhanced camera session started successfully")
            }
        }
    }
    
    private func reconfigureSession(useFrontCamera: Bool) {
        guard let session = captureSession else {
            print("📷 No capture session available")
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        print("📷 Reconfiguring session for \(useFrontCamera ? "front" : "back") camera")
        
        // Temporarily stop the session while reconfiguring
        if session.isRunning {
            session.stopRunning()
            print("📷 Temporarily stopped session for reconfiguration")
        }
        
        session.beginConfiguration()
        
        // Remove existing input
        if let currentInput = currentInput {
            session.removeInput(currentInput)
            print("📷 Removed existing camera input")
        }
        
        // Add new input
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: useFrontCamera ? .front : .back) else {
            print("📷 Failed to get camera device for switch")
            session.commitConfiguration()
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) {
                session.addInput(input)
                currentInput = input
                print("📷 Successfully added new camera input")
            } else {
                print("📷 Failed to add new camera input")
                session.commitConfiguration()
                Task { @MainActor in
                    self.isConfiguring = false
                }
                return
            }
        } catch {
            print("📷 Failed to create new camera input: \(error)")
            session.commitConfiguration()
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        session.commitConfiguration()
        print("📷 Session reconfiguration completed")
        
        // Restart the session
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            session.startRunning()
            print("📷 Restarted session after reconfiguration")
            
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                self.isSessionRunning = true
                self.isConfiguring = false
                print("✅ Camera switch completed successfully")
            }
        }
    }
}

// MARK: - Enhanced Camera Preview View
struct EnhancedCameraPreviewView: View {
    @ObservedObject var cameraManager: EnhancedCameraManager
    let useFrontCamera: Bool
    let isActive: Bool
    
    var body: some View {
        ZStack {
            Color.black
            
            if let session = cameraManager.captureSession, cameraManager.isSessionRunning {
                CameraPreviewRepresentable(session: session)
            } else {
                // Loading state while camera initializes
                VStack {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Starting camera...")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.top, 8)
                }
            }
        }
        .onAppear {
            if isActive && !cameraManager.isSessionRunning {
                cameraManager.startSession(useFrontCamera: useFrontCamera)
            }
        }
        .onChange(of: useFrontCamera) { newValue in
            if isActive {
                cameraManager.switchCamera(useFrontCamera: newValue)
            }
        }
    }
}

// MARK: - Enhanced Camera Preview Representable
struct CameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession
    
    class PreviewView: UIView {
        override class var layerClass: AnyClass {
            return AVCaptureVideoPreviewLayer.self
        }
        
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            return layer as! AVCaptureVideoPreviewLayer
        }
    }
    
    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        view.videoPreviewLayer.connection?.videoOrientation = .portrait
        

        return view
    }
    
    func updateUIView(_ uiView: PreviewView, context: Context) {
        // Update frame and orientation
        CATransaction.begin()
        CATransaction.setAnimationDuration(0)
        uiView.videoPreviewLayer.frame = uiView.bounds
        uiView.videoPreviewLayer.connection?.videoOrientation = .portrait
        CATransaction.commit()
    }
}

// MARK: - Photo Capture Delegate
class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (UIImage?) -> Void
    
    init(completion: @escaping (UIImage?) -> Void) {
        self.completion = completion
        super.init()
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            print("📷 Error capturing photo: \(error)")
            completion(nil)
            return
        }
        
        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            print("📷 Failed to create image from photo data")
            completion(nil)
            return
        }
        
        completion(image)
    }
}

// MARK: - Image Picker for Photo Library
struct FirstScanImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.presentationMode) var presentationMode
    let onImageSelected: () -> Void
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true // Allow cropping/editing
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: FirstScanImagePicker
        
        init(_ parent: FirstScanImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            // Prefer edited image if available, otherwise use original
            if let editedImage = info[.editedImage] as? UIImage {
                processSelectedImage(editedImage)
            } else if let originalImage = info[.originalImage] as? UIImage {
                processSelectedImage(originalImage)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        private func processSelectedImage(_ image: UIImage) {
            // Ensure image is in correct orientation and inverted
            let correctedImage = image.fixOrientation()
            let invertedImage = correctedImage.invertedImage() ?? correctedImage
            
            // Update UI
            DispatchQueue.main.async {
                self.parent.image = invertedImage
                self.parent.onImageSelected()
            }
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

// MARK: - UIImage Extensions
extension UIImage {
    func invertedImage() -> UIImage? {
        let context = CIContext(options: nil)
        guard let currentFilter = CIFilter(name: "CIColorInvert") else { return nil }
        currentFilter.setValue(CIImage(image: self), forKey: kCIInputImageKey)
        guard let output = currentFilter.outputImage,
              let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cgImage, scale: scale, orientation: imageOrientation)
    }

    func fixOrientation() -> UIImage {
        if imageOrientation == .up { return self }
        
        var transform = CGAffineTransform.identity
        
        switch imageOrientation {
        case .down, .downMirrored:
            transform = transform.translatedBy(x: size.width, y: size.height)
            transform = transform.rotated(by: .pi)
        case .left, .leftMirrored:
            transform = transform.translatedBy(x: size.width, y: 0)
            transform = transform.rotated(by: .pi/2)
        case .right, .rightMirrored:
            transform = transform.translatedBy(x: 0, y: size.height)
            transform = transform.rotated(by: -.pi/2)
        case .up, .upMirrored:
            break
        @unknown default:
            break
        }
        
        switch imageOrientation {
        case .upMirrored, .downMirrored:
            transform = transform.translatedBy(x: size.width, y: 0)
            transform = transform.scaledBy(x: -1, y: 1)
        case .leftMirrored, .rightMirrored:
            transform = transform.translatedBy(x: size.height, y: 0)
            transform = transform.scaledBy(x: -1, y: 1)
        default:
            break
        }
        
        let ctx = CGContext(data: nil,
                          width: Int(size.width),
                          height: Int(size.height),
                          bitsPerComponent: cgImage!.bitsPerComponent,
                          bytesPerRow: 0,
                          space: cgImage!.colorSpace!,
                          bitmapInfo: cgImage!.bitmapInfo.rawValue)!
        
        ctx.concatenate(transform)
        
        switch imageOrientation {
        case .left, .leftMirrored, .right, .rightMirrored:
            ctx.draw(cgImage!, in: CGRect(x: 0, y: 0, width: size.height, height: size.width))
        default:
            ctx.draw(cgImage!, in: CGRect(x: 0, y: 0, width: size.width, height: size.height))
        }
        
        guard let newCGImage = ctx.makeImage() else { return self }
        return UIImage(cgImage: newCGImage)
    }
}

// MARK: - Alert Extensions for Enhanced FirstScanView
extension FirstScanView {
    var alertsAndSheets: some View {
        Group {
            EmptyView()
                .sheet(isPresented: $showImagePicker) {
                    FirstScanImagePicker(image: Binding(
                        get: { capturedImages[currentViewIndex] },
                        set: { newImage in
                            if let image = newImage {
                                handleImageCaptured(image: image)
                            }
                        }
                    ), onImageSelected: {
                        // Image handling is done in the binding setter
                    })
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
    }
}

// MARK: - Preview
struct FirstScanView_Previews: PreviewProvider {
    static var previews: some View {
        FirstScanView(gender: "Female")
    }
}
