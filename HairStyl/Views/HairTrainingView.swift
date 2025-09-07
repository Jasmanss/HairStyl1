import SwiftUI
import PhotosUI

struct HairTrainingView: View {
    @StateObject private var trainingService = HairTrainingService.shared
    @State private var selectedCategory: HairCategory = .hairHealth
    @State private var selectedImages: [UIImage] = []
    @State private var description: String = ""
    @State private var expectedScore: Int = 50
    @State private var showingImagePicker = false
    @State private var showingTrainingStats = false
    @State private var isAddingTrainingData = false
    
    // Hair-specific dark gradient theme
    private let theme: (gradient: LinearGradient, color: Color) = (
        gradient: LinearGradient(
            colors: [Color(hex: "1B4332"), Color(hex: "2D5A3D"), Color(hex: "40916C")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        ),
        color: Color(hex: "1B4332")
    )
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 16) {
                        Text("AI Training Center")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.black)
                            .multilineTextAlignment(.center)
                        
                        Text("Add reference images to improve AI analysis accuracy")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)
                    
                    // Training Stats Card
                    TrainingStatsCard(trainingService: trainingService, theme: theme)
                    
                    // Add Training Data Section
                    AddTrainingDataSection(
                        selectedCategory: $selectedCategory,
                        selectedImages: $selectedImages,
                        description: $description,
                        expectedScore: $expectedScore,
                        showingImagePicker: $showingImagePicker,
                        isAddingTrainingData: $isAddingTrainingData,
                        trainingService: trainingService,
                        theme: theme
                    )
                    
                    // Training Data List
                    TrainingDataListSection(trainingService: trainingService, theme: theme)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        // Handle back navigation
                    }
                    .foregroundColor(theme.color)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingTrainingStats = true
                    }) {
                        Image(systemName: "chart.bar.fill")
                            .foregroundColor(theme.color)
                    }
                }
            }
        }
        .sheet(isPresented: $showingTrainingStats) {
            TrainingStatsView(trainingService: trainingService, theme: theme)
        }
    }
}

// MARK: - Training Stats Card
struct TrainingStatsCard: View {
    @ObservedObject var trainingService: HairTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(theme.color)
                
                Text("Training Progress")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
            }
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(Array(trainingService.getTrainingStats().prefix(6)), id: \.key) { category, count in
                    TrainingStatItem(
                        category: category,
                        count: count,
                        theme: theme
                    )
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

struct TrainingStatItem: View {
    let category: HairCategory
    let count: Int
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 8) {
            Text(category.rawValue)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.black)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            
            Text("\(count)")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(theme.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Add Training Data Section
struct AddTrainingDataSection: View {
    @Binding var selectedCategory: HairCategory
    @Binding var selectedImages: [UIImage]
    @Binding var description: String
    @Binding var expectedScore: Int
    @Binding var showingImagePicker: Bool
    @Binding var isAddingTrainingData: Bool
    @ObservedObject var trainingService: HairTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 20) {
            // Category Selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Select Category")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                Picker("Category", selection: $selectedCategory) {
                    ForEach(HairCategory.allCases, id: \.self) { category in
                        Text(category.rawValue).tag(category)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .padding()
                .background(Color.white)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
            }
            
            // Category Description
            VStack(alignment: .leading, spacing: 8) {
                Text("Description")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
                
                Text(selectedCategory.description)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.black)
                    .padding(12)
                    .background(Color.gray.opacity(0.05))
                    .cornerRadius(8)
            }
            
            // Score Selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Expected Score")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                VStack(spacing: 8) {
                    HStack {
                        Text("\(expectedScore)%")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(theme.color)
                        
                        Spacer()
                        
                        Text(trainingService.getScoreDescription(for: expectedScore, category: selectedCategory))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.gray)
                    }
                    
                    Slider(value: Binding(
                        get: { Double(expectedScore) },
                        set: { expectedScore = Int($0) }
                    ), in: 0...100, step: 5)
                    .accentColor(theme.color)
                    
                    HStack {
                        Text("0%")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                        Spacer()
                        Text("100%")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                    }
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                )
            }
            
            // Image Selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Reference Images")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                if selectedImages.isEmpty {
                    addImagesButton
                } else {
                    selectedImagesView
                }
            }
            
            // Description Input
            VStack(alignment: .leading, spacing: 12) {
                Text("Description")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.black)
                
                TextField("Describe the hair condition in these images...", text: $description, axis: .vertical)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                    .lineLimit(3...6)
            }
            
            // Add Training Data Button
            addTrainingDataButton
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
        .sheet(isPresented: $showingImagePicker) {
            TrainingImagePicker(selectedImages: $selectedImages)
        }
    }
    
    // MARK: - Computed Views
    
    private var addImagesButton: some View {
        Button(action: {
            showingImagePicker = true
        }) {
            VStack(spacing: 12) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 32))
                    .foregroundColor(theme.color)
                
                Text("Add Reference Images")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(theme.color)
                
                Text("Select photos that represent this hair condition")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    private var selectedImagesView: some View {
        VStack(spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(0..<selectedImages.count, id: \.self) { index in
                        selectedImageItem(for: index)
                    }
                    
                    addMoreButton
                }
                .padding(.horizontal, 4)
            }
        }
    }
    
    private func selectedImageItem(for index: Int) -> some View {
        Image(uiImage: selectedImages[index])
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(width: 80, height: 80)
            .clipped()
            .cornerRadius(8)
            .overlay(
                removeImageButton(for: index),
                alignment: .topTrailing
            )
    }
    
    private func removeImageButton(for index: Int) -> some View {
        Button(action: {
            selectedImages.remove(at: index)
        }) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 20))
                .foregroundColor(.white)
                .background(Color.black.opacity(0.6))
                .clipShape(Circle())
        }
        .padding(4)
    }
    
    private var addMoreButton: some View {
        Button(action: {
            showingImagePicker = true
        }) {
            VStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 20))
                    .foregroundColor(theme.color)
                Text("Add More")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(theme.color)
            }
            .frame(width: 80, height: 80)
            .background(Color.gray.opacity(0.05))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
    
    private var addTrainingDataButton: some View {
        let isDisabled = selectedImages.isEmpty || description.isEmpty || isAddingTrainingData
        
        return Button(action: {
            addTrainingData()
        }) {
            HStack {
                if isAddingTrainingData {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 18))
                }
                
                Text(isAddingTrainingData ? "Adding..." : "Add Training Data")
                    .font(.system(size: 16, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(theme.gradient)
            .cornerRadius(12)
            .shadow(color: theme.color.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.6 : 1.0)
    }
    
    private func addTrainingData() {
        guard !selectedImages.isEmpty && !description.isEmpty else { return }
        
        isAddingTrainingData = true
        
        trainingService.addTrainingData(
            category: selectedCategory,
            images: selectedImages,
            description: description,
            expectedScore: expectedScore
        )
        
        // Reset form
        selectedImages = []
        description = ""
        expectedScore = 50
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isAddingTrainingData = false
        }
    }
}

// MARK: - Training Data List Section
struct TrainingDataListSection: View {
    @ObservedObject var trainingService: HairTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "list.bullet")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.color)
                
                Text("Training Data")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.black)
                
                Spacer()
                
                Text("\(trainingService.trainingData.count) items")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            if trainingService.trainingData.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.stack")
                        .font(.system(size: 32))
                        .foregroundColor(.gray)
                    
                    Text("No Training Data")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.gray)
                    
                    Text("Add reference images above to start training the AI")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(trainingService.trainingData) { data in
                        TrainingDataItem(data: data, trainingService: trainingService, theme: theme)
                    }
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

struct TrainingDataItem: View {
    let data: HairTrainingData
    @ObservedObject var trainingService: HairTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(data.category.rawValue)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                    
                    Text("\(data.expectedScore)% - \(trainingService.getScoreDescription(for: data.expectedScore, category: data.category))")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(theme.color)
                }
                
                Spacer()
                
                Button(action: {
                    trainingService.removeTrainingData(data)
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                        .foregroundColor(.red)
                }
            }
            
            Text(data.description)
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.black)
                .lineLimit(2)
            
            HStack {
                Text("\(data.referenceImages.count) images")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
                
                Spacer()
                
                Text(data.createdAt, style: .date)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.gray)
            }
        }
        .padding(16)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - Training Stats View
struct TrainingStatsView: View {
    @ObservedObject var trainingService: HairTrainingService
    let theme: (gradient: LinearGradient, color: Color)
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    Text("Training Statistics")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .padding(.top, 30)
                    
                    // Overall Stats
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.color)
                            
                            Text("Overall Progress")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                            
                            Spacer()
                        }
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 16) {
                            TrainingStatCard(
                                title: "Total Items",
                                value: "\(trainingService.trainingData.count)",
                                icon: "photo.stack",
                                theme: theme
                            )
                            
                            TrainingStatCard(
                                title: "Categories",
                                value: "\(trainingService.getTrainingStats().filter { $0.value > 0 }.count)",
                                icon: "folder.fill",
                                theme: theme
                            )
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                    
                    // Category Breakdown
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "list.bullet")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.color)
                            
                            Text("Category Breakdown")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.black)
                            
                            Spacer()
                        }
                        
                        VStack(spacing: 12) {
                            ForEach(HairCategory.allCases, id: \.self) { category in
                                let count = trainingService.getTrainingStats()[category] ?? 0
                                CategoryStatRow(
                                    category: category,
                                    count: count,
                                    theme: theme
                                )
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .background(Color(hex: "F8F9FA"))
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(theme.color)
                }
            }
        }
    }
}

struct TrainingStatCard: View {
    let title: String
    let value: String
    let icon: String
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(theme.color)
            
            Text(value)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.black)
            
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
    }
}

struct CategoryStatRow: View {
    let category: HairCategory
    let count: Int
    let theme: (gradient: LinearGradient, color: Color)
    
    var body: some View {
        HStack {
            Text(category.rawValue)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.black)
            
            Spacer()
            
            Text("\(count)")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(theme.color)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Image Picker
struct TrainingImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImages: [UIImage]
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.selectionLimit = 10
        config.filter = .images
        
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: TrainingImagePicker
        
        init(_ parent: TrainingImagePicker) {
            self.parent = parent
        }
        
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()
            
            for result in results {
                result.itemProvider.loadObject(ofClass: UIImage.self) { object, error in
                    if let image = object as? UIImage {
                        DispatchQueue.main.async {
                            self.parent.selectedImages.append(image)
                        }
                    }
                }
            }
        }
    }
}

struct HairTrainingView_Previews: PreviewProvider {
    static var previews: some View {
        HairTrainingView()
    }
} 