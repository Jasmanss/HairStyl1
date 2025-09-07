import SwiftUI
import UserNotifications

// Import the services that are used in this file
// Note: UserDataManager is defined in SupabaseAuthService.swift
// and SupabaseAuthService is also defined in the same file

struct SettingsView: View {
    let onSignOut: () -> Void
    let onDeleteAccount: () -> Void
    @State private var notificationsEnabled: Bool = true
    @State private var showingProfile = false
    @State private var checkingNotificationStatus = true
    @State private var showingDeleteAccountAlert = false
    @State private var isDeletingAccount = false
    
    init(onSignOut: @escaping () -> Void = {}, onDeleteAccount: @escaping () -> Void = {}) {
        self.onSignOut = onSignOut
        self.onDeleteAccount = onDeleteAccount
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Settings")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                
                SettingSection(title: "Account") {
                    SettingRow(icon: "person.fill", title: "Profile") {
                        showingProfile = true
                    }
                    SettingRow(
                        icon: "bell.fill",
                        title: "Notifications",
                        hasToggle: true,
                        isOn: $notificationsEnabled,
                        onToggle: handleNotificationToggle
                    )
                    SettingRow(icon: "lock.fill", title: "Privacy") {
                        openPrivacyURL()
                    }
                }
                
                SettingSection(title: "App") {
                    SettingRow(icon: "questionmark.circle.fill", title: "Help & Support") {
                        openSupportURL()
                    }
                    SettingRow(icon: "info.circle.fill", title: "About") {
                        openAboutURL()
                    }
                }
                
                Button(action: {
                    onSignOut()
                }) {
                    Text("Sign Out")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.red.opacity(0.8))
                        .cornerRadius(12)
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                
                // Delete Account Button
                Button(action: {
                    showingDeleteAccountAlert = true
                }) {
                    Text("Delete Account")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.red)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
        }
        .background(Color.white)
        .onAppear {
            checkNotificationPermission()
        }
        .sheet(isPresented: $showingProfile) {
            ProfileEditView()
        }
        .alert("Delete Account", isPresented: $showingDeleteAccountAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteUserAccount()
            }
        } message: {
            Text("This action cannot be undone. All your data including scans, profile information, and account details will be permanently deleted.")
        }
    }
    
    // MARK: - Functions
    
    private func checkNotificationPermission() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.notificationsEnabled = (settings.authorizationStatus == .authorized)
                self.checkingNotificationStatus = false
            }
        }
    }
    
    private func handleNotificationToggle() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                if self.notificationsEnabled {
                    // User wants to disable notifications - show alert to go to settings
                    self.showNotificationSettingsAlert(isEnabling: false)
                } else {
                    // User wants to enable notifications
                    if settings.authorizationStatus == .notDetermined {
                        // First time requesting permission
                        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                            DispatchQueue.main.async {
                                self.notificationsEnabled = granted
                                if !granted && error == nil {
                                    // User denied permission, show settings alert
                                    self.showNotificationSettingsAlert(isEnabling: true)
                                }
                            }
                        }
                    } else if settings.authorizationStatus == .denied {
                        // Previously denied, direct to settings
                        self.showNotificationSettingsAlert(isEnabling: true)
                    } else {
                        // Already authorized
                        self.notificationsEnabled = true
                    }
                }
            }
        }
    }
    
    private func showNotificationSettingsAlert(isEnabling: Bool) {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString) else {
            return
        }
        
        let title = isEnabling ? "Enable Notifications" : "Disable Notifications"
        let message = isEnabling ?
            "To enable notifications, please go to Settings > Notifications > HAIRSTYL and turn on Allow Notifications." :
            "To disable notifications, please go to Settings > Notifications > HAIRSTYL and turn off Allow Notifications."
        
        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { _ in
            UIApplication.shared.open(settingsUrl)
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in
            // Revert toggle state
            self.checkNotificationPermission()
        })
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootViewController = window.rootViewController {
            rootViewController.present(alert, animated: true)
        }
    }
    
    private func openPrivacyURL() {
        if let url = URL(string: "https://hairstylprivacypolicy.carrd.co/") {
            UIApplication.shared.open(url)
        }
    }
    
    private func openSupportURL() {
        if let url = URL(string: "https://www.instagram.com/hairstyl_app/") {
            UIApplication.shared.open(url)
        }
    }
    
    private func openAboutURL() {
        if let url = URL(string: "https://hairstyl.app/about") {
            UIApplication.shared.open(url)
        }
    }
    
    private func deleteUserAccount() {
        Task {
            do {
                try await SupabaseAuthService.shared.deleteUserAccount()
                
                await MainActor.run {
                    // Navigate back to login view using the delete account callback
                    onDeleteAccount()
                }
            } catch {
                await MainActor.run {
                    // Show error alert
                    let alert = UIAlertController(
                        title: "Error",
                        message: "Failed to delete account: \(error.localizedDescription)",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first {
                        window.rootViewController?.present(alert, animated: true)
                    }
                }
            }
        }
    }
}

struct SettingSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.gray)
                .padding(.horizontal, 20)
            
            content
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.black.opacity(0.03))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.black.opacity(0.1), lineWidth: 1)
                )
                .padding(.horizontal, 20)
        }
    }
}

struct SettingRow: View {
    let icon: String
    let title: String
    var hasToggle: Bool = false
    @Binding var isOn: Bool
    var onToggle: (() -> Void)?
    var action: (() -> Void)?
    
    init(icon: String, title: String, action: (() -> Void)? = nil) {
        self.icon = icon
        self.title = title
        self.hasToggle = false
        self._isOn = .constant(false)
        self.onToggle = nil
        self.action = action
    }
    
    init(icon: String, title: String, hasToggle: Bool, isOn: Binding<Bool>, onToggle: (() -> Void)?) {
        self.icon = icon
        self.title = title
        self.hasToggle = hasToggle
        self._isOn = isOn
        self.onToggle = onToggle
        self.action = nil
    }
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.black)
                .frame(width: 28)
            
            Text(title)
                .font(.system(size: 16))
                .foregroundColor(.black)
            
            Spacer()
            
            if hasToggle {
                Toggle("", isOn: $isOn)
                    .labelsHidden()
                    .onTapGesture {
                        // Prevent double toggle when tapping the toggle itself
                    }
            } else {
                Image(systemName: "chevron.right")
                    .foregroundColor(.gray)
                    .font(.system(size: 14))
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .contentShape(Rectangle()) // Makes entire area tappable
        .onTapGesture {
            if hasToggle {
                isOn.toggle()
                onToggle?()
            } else {
                action?()
            }
        }
    }
}

struct ProfileEditView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var firstName: String = ""
    @State private var age: Int = 25
    @State private var gender: String = "Male"
    @State private var signInMethod: String = "Apple" // or "Google"
    @State private var showingAgePicker = false
    @State private var showingSaveSuccess = false
    @FocusState private var firstNameFieldIsFocused: Bool
    @StateObject private var userDataManager = UserDataManager.shared
    
    let genderOptions = ["Male", "Female"]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Custom header with divider
                VStack(spacing: 0) {
                    HStack {
                        Button("Cancel") {
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.red)
                        
                        Spacer()
                        
                        Text("Profile")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.black)
                        
                        Spacer()
                        
                        Button("Save") {
                            saveProfile()
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 15)
                    
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 0.5)
                }
                .background(Color.white)
                
                ScrollView {
                    VStack(spacing: 25) {
                        // Form Fields - shifted down 15%
                        VStack(spacing: 20) {
                            // First Name
                            ProfileField(title: "First Name") {
                                ZStack(alignment: .leading) {
                                    if firstName.isEmpty {
                                        Text("Enter your first name")
                                            .foregroundColor(Color.gray.opacity(0.4))
                                            .font(.system(size: 16))
                                            .padding(.horizontal, 16)
                                    }
                                    TextField("", text: $firstName)
                                        .font(.system(size: 16))
                                        .foregroundColor(.black)
                                        .accentColor(.black) // Black cursor
                                        .textFieldStyle(CustomTextFieldStyle())
                                        .focused($firstNameFieldIsFocused)
                                }
                            }
                            
                            // Age
                            ProfileField(title: "Age") {
                                Button(action: { showingAgePicker = true }) {
                                    HStack {
                                        Text("\(age)")
                                            .foregroundColor(.black)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 17) // Increased from 12 to 17 (10 points taller)
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(8)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            
                            // Gender
                            ProfileField(title: "Gender") {
                                HStack(spacing: 0) {
                                    ForEach(genderOptions, id: \.self) { option in
                                        Button(action: {
                                            gender = option
                                        }) {
                                            Text(option)
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(gender == option ? .white : .black)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 12)
                                                .background(gender == option ? Color.black : Color.clear)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                )
                            }
                            
                            // Sign-in Method
                            ProfileField(title: "Sign-in Method") {
                                HStack {
                                    if signInMethod.lowercased() == "apple" {
                                        Image(systemName: "applelogo")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(.black)
                                            .frame(width: 20, height: 20)
                                            .background(Color.white)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                                    } else if signInMethod.lowercased() == "google" {
                                        Image("google_logo") // You'll need to add this asset
                                            .resizable()
                                            .aspectRatio(contentMode: .fit)
                                            .frame(width: 20, height: 20)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                                    } else {
                                        Image(systemName: "person.circle.fill")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundColor(.blue)
                                            .frame(width: 20, height: 20)
                                            .background(Color.white)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                                    }
                                    
                                    Text(signInMethod)
                                        .font(.system(size: 16))
                                        .foregroundColor(.black)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, UIScreen.main.bounds.height * 0.05) // 15% down adjusted to 5% for better spacing
                        
                        Spacer(minLength: 100)
                    }
                }
                .background(Color.white)
            }
            .navigationBarHidden(true) // Hide default nav bar since we're using custom
            .sheet(isPresented: $showingAgePicker) {
                NavigationView {
                    Picker("Age", selection: $age) {
                        ForEach(12...80, id: \.self) { age in
                            Text("\(age)").tag(age)
                        }
                    }
                    .pickerStyle(.wheel)
                    .navigationTitle("Select Age")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Done") {
                                showingAgePicker = false
                            }
                        }
                    }
                }
                .presentationDetents([.height(250)])
            }
            .alert("Profile Updated", isPresented: $showingSaveSuccess) {
                Button("OK") {
                    presentationMode.wrappedValue.dismiss()
                }
            } message: {
                Text("Your profile has been successfully updated.")
            }
        }
        .ignoresSafeArea(.keyboard) // Prevent keyboard from affecting background views
        .onAppear {
            loadUserProfile()
        }
    }
    
    private func loadUserProfile() {
        // Load user data from the global manager
        if let userData = userDataManager.userData {
            self.firstName = userData.firstName
            self.age = userData.age ?? 25
            self.gender = userData.gender ?? "Male"
            self.signInMethod = SupabaseAuthService.shared.getUserSignInMethod()
        } else {
            // Fallback to UserDefaults if data not loaded yet
            self.firstName = UserDefaults.standard.string(forKey: "userFirstName") ?? ""
            self.age = UserDefaults.standard.integer(forKey: "userAge") != 0 ? UserDefaults.standard.integer(forKey: "userAge") : 25
            self.gender = UserDefaults.standard.string(forKey: "userGender") ?? "Male"
            self.signInMethod = UserDefaults.standard.string(forKey: "userSignInMethod") ?? "Apple"
            
            // Load data if not already loaded
            if !userDataManager.isLoaded {
                Task {
                    await userDataManager.loadUserData()
                }
            }
        }
    }
    
    private func saveProfile() {
        // Save user data using the global manager
        Task {
            await userDataManager.updateUserData(firstName: firstName, age: age, gender: gender)
            
            await MainActor.run {
                showingSaveSuccess = true
            }
        }
    }
}

struct ProfileField<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.black)
            
            content
        }
    }
}

struct CustomTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(.horizontal, 16)
            .padding(.vertical, 17) // Increased from 12 to 17 (10 points taller)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
            )
    }
}
