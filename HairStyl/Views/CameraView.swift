import SwiftUI
import AVFoundation

struct CameraView: UIViewRepresentable {
    @Binding var isCameraAuthorized: Bool
    @Binding var showPermissionAlert: Bool
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeUIView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        context.coordinator.setupCamera(in: view)
        return view
    }
    
    func updateUIView(_ uiView: PreviewContainerView, context: Context) {
        context.coordinator.updatePreviewLayerFrame(in: uiView)
    }
    
    class Coordinator: NSObject {
        let parent: CameraView
        var captureSession: AVCaptureSession?
        var previewLayer: AVCaptureVideoPreviewLayer?
        
        init(_ parent: CameraView) {
            self.parent = parent
            super.init()
        }
        
        func setupCamera(in view: PreviewContainerView) {
            setupCaptureSession(in: view)
        }
        
        func setupCaptureSession(in view: PreviewContainerView) {
            let session = AVCaptureSession()
            session.sessionPreset = .photo
            
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                return
            }
            session.addInput(input)
            
            let previewLayer = AVCaptureVideoPreviewLayer(session: session)
            previewLayer.videoGravity = .resizeAspectFill
            previewLayer.masksToBounds = true
            view.setPreviewLayer(previewLayer)
            
            self.captureSession = session
            self.previewLayer = previewLayer
            
            DispatchQueue.global(qos: .userInitiated).async {
                session.startRunning()
            }
        }
        
        func updatePreviewLayerFrame(in view: PreviewContainerView) {
            view.updatePreviewLayerFrame()
        }
        
        func stopSession() {
            captureSession?.stopRunning()
        }
    }
}

class PreviewContainerView: UIView {
    private var previewLayer: AVCaptureVideoPreviewLayer?
    
    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer?.frame = bounds
        previewLayer?.cornerRadius = 20
    }
    
    func setPreviewLayer(_ layer: AVCaptureVideoPreviewLayer) {
        previewLayer?.removeFromSuperlayer()
        previewLayer = layer
        layer.frame = bounds
        layer.cornerRadius = 20
        layer.masksToBounds = true
        self.layer.addSublayer(layer)
    }
    
    func updatePreviewLayerFrame() {
        previewLayer?.frame = bounds
        previewLayer?.cornerRadius = 20
    }
}
