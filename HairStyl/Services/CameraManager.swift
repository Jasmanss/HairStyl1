import SwiftUI
import AVFoundation
import UIKit

// MARK: - Photo Capture Delegate
class HSPhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (UIImage?) -> Void
    
    init(completion: @escaping (UIImage?) -> Void) {
        self.completion = completion
        super.init()
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            print("Error capturing photo: \(error)")
            completion(nil)
            return
        }
        
        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            print("Failed to create image from photo data")
            completion(nil)
            return
        }
        
        completion(image)
    }
}

// MARK: - Camera Manager
@MainActor
class CameraManager: ObservableObject {
    @Published var captureSession: AVCaptureSession?
    private var currentInput: AVCaptureDeviceInput?
    private var photoOutput: AVCapturePhotoOutput?
    private let sessionQueue = DispatchQueue(label: "camera.session.queue", qos: .userInitiated)
    private var isSessionRunning = false
    private var currentCameraPosition: AVCaptureDevice.Position = .front
    private var photoCaptureDelegate: HSPhotoCaptureDelegate?
    private var isCapturing = false
    private var isConfiguring = false
    var onCapture: ((UIImage) -> Void)?
    
    func startSession(useFrontCamera: Bool) {
        guard !isSessionRunning && !isConfiguring else {
            print("Session already running or configuring")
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
        guard newPosition != currentCameraPosition && !isConfiguring else {
            print("Camera switch ignored - same position or configuring")
            return
        }
        
        sessionQueue.async { [weak self] in
            Task { @MainActor in
                self?.currentCameraPosition = newPosition
            }
            self?.reconfigureSession(useFrontCamera: useFrontCamera)
        }
    }
    
    func capturePhoto() {
        guard !isCapturing && !isConfiguring else {
            print("Already capturing or configuring, ignoring request")
            return
        }
        
        print("CameraManager: capturePhoto() called")
        isCapturing = true
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            guard let photoOutput = self.photoOutput else {
                print("Photo output not available")
                self.isCapturing = false
                return
            }
            
            guard self.isSessionRunning, let session = self.captureSession, session.isRunning else {
                print("Session not running")
                self.isCapturing = false
                return
            }
            
            let settings = AVCapturePhotoSettings()
            settings.flashMode = .off
            
            print("Creating photo capture delegate")
            self.photoCaptureDelegate = HSPhotoCaptureDelegate { [weak self] image in
                print("Photo capture delegate callback received")
                DispatchQueue.main.async {
                    defer {
                        self?.isCapturing = false
                        self?.photoCaptureDelegate = nil
                    }
                    
                    if let image = image {
                        print("Photo captured successfully - calling onCapture")
                        self?.onCapture?(image)
                    } else {
                        print("Failed to capture photo")
                    }
                }
            }
            
            photoOutput.capturePhoto(with: settings, delegate: self.photoCaptureDelegate!)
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
            print("Failed to get camera device")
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
                print("Failed to add camera input")
                Task { @MainActor in
                    self.isConfiguring = false
                }
                return
            }
        } catch {
            print("Failed to create camera input: \(error)")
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
            print("Failed to add photo output")
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        Task { @MainActor in
            self.captureSession = session
            self.currentCameraPosition = useFrontCamera ? .front : .back
        }
        
        // Start the session and update state
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            session.startRunning()
            
            Task { @MainActor in
                self?.isSessionRunning = true
                self?.isConfiguring = false
                print("✅ Camera session started successfully")
            }
        }
    }
    
    private func reconfigureSession(useFrontCamera: Bool) {
        guard let session = captureSession else { return }
        
        Task { @MainActor in
            self.isConfiguring = true
        }
        
        session.beginConfiguration()
        
        // Remove existing input
        if let currentInput = currentInput {
            session.removeInput(currentInput)
        }
        
        // Add new input
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: useFrontCamera ? .front : .back) else {
            print("Failed to get camera device for switch")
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
            } else {
                print("Failed to add new camera input")
                session.commitConfiguration()
                Task { @MainActor in
                    self.isConfiguring = false
                }
                return
            }
        } catch {
            print("Failed to create new camera input: \(error)")
            session.commitConfiguration()
            Task { @MainActor in
                self.isConfiguring = false
            }
            return
        }
        
        session.commitConfiguration()
        
        Task { @MainActor in
            self.isConfiguring = false
        }
    }
}

// MARK: - Camera Preview Representable
struct HSCameraPreviewRepresentable: UIViewRepresentable {
    let session: AVCaptureSession?
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // Remove existing preview layers
        uiView.layer.sublayers?.removeAll { $0 is AVCaptureVideoPreviewLayer }
        
        guard let session = session else { return }
        
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = uiView.bounds
        
        uiView.layer.addSublayer(previewLayer)
        
        // Ensure the session is running
        DispatchQueue.global(qos: .userInitiated).async {
            if !session.isRunning {
                session.startRunning()
            }
        }
    }
}

// MARK: - Camera Preview View
struct CameraPreviewView: View {
    @Binding var useFrontCamera: Bool
    @Binding var cameraManager: CameraManager?
    let currentViewIndex: Int
    let onCapture: (UIImage) -> Void
    @StateObject private var localCameraManager = CameraManager()
    @State private var sessionInitialized = false
    
    var body: some View {
        ZStack {
            Color.black
            if let session = localCameraManager.captureSession {
                HSCameraPreviewRepresentable(session: session)
            }
        }
        .onAppear {
            print("CameraPreviewView appeared for index \(currentViewIndex)")
            setupCamera()
        }
        .onChange(of: useFrontCamera) { newValue in
            print("Camera switched to: \(newValue ? "front" : "back")")
            // Add delay to prevent rapid switching issues
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                localCameraManager.switchCamera(useFrontCamera: newValue)
            }
        }
        .onDisappear {
            print("CameraPreviewView disappeared for index \(currentViewIndex)")
            sessionInitialized = false
            localCameraManager.stopSession()
        }
    }
    
    private func setupCamera() {
        guard !sessionInitialized else { return }
        
        localCameraManager.onCapture = onCapture
        cameraManager = localCameraManager
        localCameraManager.startSession(useFrontCamera: useFrontCamera)
        sessionInitialized = true
    }
}

// MARK: - Image Picker
struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.presentationMode) var presentationMode
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        
        init(_ parent: ImagePickerView) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.image = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
