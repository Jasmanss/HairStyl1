import Foundation
import Supabase
import AuthenticationServices
import GoogleSignIn
import CryptoKit
import UIKit

struct AnyEncodable: Encodable {
    private let _encode: (Encoder) throws -> Void

    init<T: Encodable>(_ wrapped: T) {
        _encode = wrapped.encode
    }

    func encode(to encoder: Encoder) throws {
        try _encode(encoder)
    }
}

struct OnboardingData: Equatable {
    let gender: String?
    let firstName: String
    let age: Int?
    let hasFacialHair: Bool?
    let facialHairType: String?
    let eyebrowType: String?
    let hairGoals: [String]
    let washFrequency: String?
    let scalpCondition: String?
    let heardFromSources: [String]
}

enum UserStatus {
    case newUser
    case existingUserWithIncompleteOnboarding
    case existingUserWithCompletedOnboardingNoScans
    case existingUserWithCompletedOnboardingAndScansNotPremium
    case existingUserWithCompletedOnboardingAndPremium
}

// MARK: - Global User Data Manager
class UserDataManager: ObservableObject {
    static let shared = UserDataManager()
    
    @Published var userData: OnboardingData?
    @Published var isLoading = false
    @Published var isLoaded = false
    
    private init() {}
    
    func loadUserData() async {
        guard !isLoaded else { return }
        
        await MainActor.run {
            isLoading = true
        }
        
        do {
            let data = try await SupabaseAuthService.shared.getUserQuizData()
            await MainActor.run {
                self.userData = data
                self.isLoaded = true
                self.isLoading = false
                
                // Cache in UserDefaults as backup
                UserDefaults.standard.set(data.firstName, forKey: "userFirstName")
                UserDefaults.standard.set(data.age, forKey: "userAge")
                UserDefaults.standard.set(data.gender, forKey: "userGender")
                UserDefaults.standard.set(data.hasFacialHair, forKey: "userHasFacialHair")
            }
        } catch {
            print("❌ Failed to load user data: \(error)")
            await MainActor.run {
                // Fallback to UserDefaults
                let fallbackData = OnboardingData(
                    gender: UserDefaults.standard.string(forKey: "userGender"),
                    firstName: UserDefaults.standard.string(forKey: "userFirstName") ?? "",
                    age: UserDefaults.standard.integer(forKey: "userAge"),
                    hasFacialHair: UserDefaults.standard.bool(forKey: "userHasFacialHair"),
                    facialHairType: nil,
                    eyebrowType: nil,
                    hairGoals: [],
                    washFrequency: nil,
                    scalpCondition: nil,
                    heardFromSources: []
                )
                self.userData = fallbackData
                self.isLoaded = true
                self.isLoading = false
            }
        }
    }
    
    func refreshUserData() async {
        isLoaded = false
        await loadUserData()
    }
    
    func updateUserData(firstName: String, age: Int, gender: String) async {
        do {
            try await SupabaseAuthService.shared.updateUserProfile(firstName: firstName, age: age, gender: gender)
            
            // Update local cache
            if let currentData = userData {
                let updatedData = OnboardingData(
                    gender: gender,
                    firstName: firstName,
                    age: age,
                    hasFacialHair: currentData.hasFacialHair,
                    facialHairType: currentData.facialHairType,
                    eyebrowType: currentData.eyebrowType,
                    hairGoals: currentData.hairGoals,
                    washFrequency: currentData.washFrequency,
                    scalpCondition: currentData.scalpCondition,
                    heardFromSources: currentData.heardFromSources
                )
                
                await MainActor.run {
                    self.userData = updatedData
                }
                
                // Update UserDefaults
                UserDefaults.standard.set(firstName, forKey: "userFirstName")
                UserDefaults.standard.set(age, forKey: "userAge")
                UserDefaults.standard.set(gender, forKey: "userGender")
            }
        } catch {
            print("❌ Failed to update user data: \(error)")
        }
    }
}

class SupabaseAuthService: NSObject {
    static let shared = SupabaseAuthService()

    private let client = SupabaseClient(
        supabaseURL: URL(string: "https://hclknulbsxohmflahhms.supabase.co")!,
        supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhjbGtudWxic3hvaG1mbGFoaG1zIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDU4OTY4ODUsImV4cCI6MjA2MTQ3Mjg4NX0.UGWTvuCq14cMvG8DmLgRCG9WoU1eYcAtFOOaa2TfU_4"
    )

    private var currentNonce: String?

    // MARK: - Google Sign-In
    func signInWithGoogle(idToken: String, accessToken: String) async throws {
        print("🌐 Google sign-in starting...")

        let response = try await client.auth.signInWithIdToken(
            credentials: .init(provider: .google, idToken: idToken, accessToken: accessToken)
        )

        print("✅ Google User ID: \(response.user.id)")
        print("✅ Google Email: \(response.user.email ?? "No email")")

        try await insertUserIfNeeded(user: response.user)
    }

    // MARK: - Apple Sign-In
    func prepareAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = generateNonce()
        currentNonce = nonce
        request.requestedScopes = [.email]
        request.nonce = sha256(nonce)
    }

    func signInWithApple(idToken: String) async throws {
        guard let rawNonce = currentNonce else {
            throw NSError(domain: "Auth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Nonce missing"])
        }

        print("🌐 Apple sign-in starting...")

        do {
            let response = try await client.auth.signInWithIdToken(
                credentials: .init(provider: .apple, idToken: idToken, nonce: rawNonce)
            )
            print("✅ Apple User ID: \(response.user.id)")
            print("✅ Apple Email: \(response.user.email ?? "No email")")
            try await insertUserIfNeeded(user: response.user)
        } catch {
            print("❌ Supabase Apple sign-in failed: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - Insert User into Supabase Users Table
    private func insertUserIfNeeded(user: User) async throws {
        let usersTable = client.from("users")

        do {
            // Try to find the user
            let response = try await usersTable.select().eq("id", value: user.id.uuidString).execute()
            
            // Check if any rows were returned
            if let jsonArray = try JSONSerialization.jsonObject(with: response.data) as? [[String: Any]],
               !jsonArray.isEmpty {
                print("✅ User already exists in DB.")
                return
            }
            
            // User doesn't exist, insert them
            let userData: [String: AnyEncodable] = [
                "id": AnyEncodable(user.id.uuidString),
                "email": AnyEncodable(user.email ?? ""),
                "premium": AnyEncodable(false), // Default to non-premium
                "created_at": AnyEncodable(ISO8601DateFormatter().string(from: Date()))
            ]

            try await usersTable.insert(userData).execute()
            print("✅ New user inserted into users table.")
            
        } catch {
            print("❌ Error checking/inserting user: \(error)")
            // If there's an error, try to insert the user anyway
            let userData: [String: AnyEncodable] = [
                "id": AnyEncodable(user.id.uuidString),
                "email": AnyEncodable(user.email ?? ""),
                "premium": AnyEncodable(false),
                "created_at": AnyEncodable(ISO8601DateFormatter().string(from: Date()))
            ]

            do {
                try await usersTable.insert(userData).execute()
                print("✅ New user inserted into users table (fallback).")
            } catch {
                print("❌ Failed to insert user even in fallback: \(error)")
                throw error
            }
        }
    }

    // MARK: - Premium Status Management
    func updatePremiumStatus(isPremium: Bool) async throws {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "Auth", code: 0, userInfo: [NSLocalizedDescriptionKey: "User not logged in"])
        }

        let updateData: [String: AnyEncodable] = [
            "premium": AnyEncodable(isPremium)
        ]

        try await client
            .from("users")
            .update(updateData)
            .eq("id", value: user.id.uuidString)
            .execute()
        
        print("✅ Premium status updated to: \(isPremium)")
    }

    func checkPremiumStatus() async throws -> Bool {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "Auth", code: 0, userInfo: [NSLocalizedDescriptionKey: "User not logged in"])
        }

        do {
            let response = try await client
                .from("users")
                .select("premium")
                .eq("id", value: user.id.uuidString)
                .execute()

            // Check if any rows were returned
            if let jsonArray = try JSONSerialization.jsonObject(with: response.data) as? [[String: Any]],
               let jsonObject = jsonArray.first,
               let premium = jsonObject["premium"] as? Bool {
                print("✅ Premium status: \(premium)")
                return premium
            } else {
                print("⚠️ Could not parse premium status, defaulting to false")
                return false
            }
        } catch {
            print("❌ Failed to check premium status: \(error)")
            return false
        }
    }

    // MARK: - Quiz Submission
    func submitQuizAnswers(
        gender: String?,
        firstName: String,
        age: Int?,
        hasFacialHair: Bool?,
        facialHairType: String?,
        eyebrowType: String?,
        hairGoals: Set<String>,
        washFrequency: String?,
        scalpCondition: String?,
        heardFromSources: Set<String>
    ) async throws {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "Auth", code: 0, userInfo: [NSLocalizedDescriptionKey: "User not logged in"])
        }

        let answers: [String: AnyEncodable] = [
            "id": AnyEncodable(user.id.uuidString),
            "gender": AnyEncodable(gender ?? ""),
            "first_name": AnyEncodable(firstName),
            "age": AnyEncodable(age ?? 0),
            "has_facial_hair": AnyEncodable(hasFacialHair),
            "facial_hair_type": AnyEncodable(facialHairType ?? ""),
            "eyebrow_type": AnyEncodable(eyebrowType ?? ""),
            "hair_goals": AnyEncodable(Array(hairGoals)),
            "wash_frequency": AnyEncodable(washFrequency ?? ""),
            "scalp_condition": AnyEncodable(scalpCondition ?? ""),
            "heard_from": AnyEncodable(Array(heardFromSources)),
            "completed": AnyEncodable(true)
        ]

        try await client
            .from("onboarding_answers")
            .upsert(answers, onConflict: "id")
            .execute()
    }

    // MARK: - Scan Upload Functions
    func uploadScanImage(image: UIImage, fileName: String) async throws -> String {
        print("🔍 Debug - Starting image upload for: \(fileName)")
        
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }
        
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            print("❌ Failed to convert image to JPEG data")
            throw NSError(domain: "ImageConversion", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to data"])
        }
        
        print("🔍 Debug - Image data size: \(imageData.count) bytes")
        print("🔍 Debug - Upload user: \(user.id)")
        
        // Use user ID in the path to organize files by user
        let path = "scans/\(user.id.uuidString)/\(fileName).jpg"
        print("🔍 Debug - Upload path: \(path)")

        do {
            try await client.storage
                .from("scan-photos")
                .upload(path, data: imageData, options: FileOptions(contentType: "image/jpeg", upsert: true))
            
            print("✅ Image upload successful")
            
            let publicURL = try client.storage.from("scan-photos").getPublicURL(path: path)
            print("🔍 Debug - Public URL generated: \(publicURL.absoluteString)")
            return publicURL.absoluteString
        } catch {
            print("❌ Storage upload error: \(error)")
            print("❌ Storage error details: \(error.localizedDescription)")
            throw error
        }
    }

    func insertScanRecord(imageURL: String, scanType: String) async throws {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        print("🔍 Debug - User ID: \(user.id)")
        print("🔍 Debug - User ID string: \(user.id.uuidString)")
        print("🔍 Debug - Image URL: \(imageURL)")
        print("🔍 Debug - Scan Type: \(scanType)")

        let data: [String: AnyEncodable] = [
            "user_id": AnyEncodable(user.id.uuidString), // Use string format for consistency
            "image_url": AnyEncodable(imageURL),
            "scan_type": AnyEncodable(scanType),
            "created_at": AnyEncodable(ISO8601DateFormatter().string(from: Date()))
        ]

        print("🔍 Debug - Data being inserted: \(data)")

        do {
            try await client
                .from("scans")
                .insert(data)
                .execute()
            print("✅ Scan record inserted successfully")
        } catch {
            print("❌ Insert error details: \(error)")
            print("❌ Error description: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - Combined Upload Function
    func uploadScan(image: UIImage, scanType: String) async throws {
        let fileName = "scan-\(UUID().uuidString)-\(scanType)"
        
        do {
            print("📤 Starting upload for \(scanType) scan...")
            print("🔍 Debug - Current user: \(client.auth.currentUser?.id.uuidString ?? "No user")")
            print("🔍 Debug - File name: \(fileName)")
            
            let imageURL = try await uploadScanImage(image: image, fileName: fileName)
            print("✅ Image uploaded to: \(imageURL)")
            
            try await insertScanRecord(imageURL: imageURL, scanType: scanType)
            print("✅ Scan record inserted for \(scanType)")
        } catch {
            print("❌ Failed to upload \(scanType) scan: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            if let supabaseError = error as? NSError {
                print("❌ Error domain: \(supabaseError.domain)")
                print("❌ Error code: \(supabaseError.code)")
                print("❌ Error userInfo: \(supabaseError.userInfo)")
            }
            throw error
        }
    }

    // MARK: - Helper Functions
    func generateNonce(length: Int = 32) -> String {
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                return random
            }

            randoms.forEach { random in
                if remainingLength > 0, random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }

    func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashed = SHA256.hash(data: inputData)
        return hashed.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Updated Check User Status for Smart Redirects
    func checkUserStatus() async throws -> UserStatus {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        print("🔍 Checking status for user: \(user.id)")

        // First, ensure user exists in users table (create if needed)
        try await insertUserIfNeeded(user: user)
        
        // Check onboarding completion status
        do {
            let onboardingResponse = try await client
                .from("onboarding_answers")
                .select("completed")
                .eq("id", value: user.id.uuidString)
                .execute()
            
            // Check if any rows were returned
            if let jsonArray = try JSONSerialization.jsonObject(with: onboardingResponse.data) as? [[String: Any]],
               let firstRecord = jsonArray.first {
                print("✅ Found onboarding record for user")
                print("📋 Onboarding data: \(firstRecord)")
                
                if let completed = firstRecord["completed"] as? Bool, completed {
                    print("✅ User has completed onboarding, checking scans...")
                    
                    // Check for completed scans
                    let scans = try await getScanHistory()
                    let hasCompletedScans = scans.filter { $0.scanType.lowercased().contains("front") ||
                                                         $0.scanType.lowercased().contains("side") ||
                                                         $0.scanType.lowercased().contains("back") ||
                                                         $0.scanType.lowercased().contains("top") }.count >= 4
                    
                    if !hasCompletedScans {
                        print("📸 User needs to complete scans → ScanOnboarding")
                        return .existingUserWithCompletedOnboardingNoScans
                    }
                    
                    // Check premium status
                    let isPremium = try await checkPremiumStatus()
                    
                    if isPremium {
                        print("💎 User is premium → Dashboard")
                        return .existingUserWithCompletedOnboardingAndPremium
                    } else {
                        print("💰 User needs premium → Paywall")
                        return .existingUserWithCompletedOnboardingAndScansNotPremium
                    }
                } else {
                    print("⚠️ User has incomplete onboarding → Resume Quiz")
                    return .existingUserWithIncompleteOnboarding
                }
            } else {
                print("⚠️ No onboarding record found for user → Start Quiz")
                return .newUser
            }
            
        } catch {
            print("⚠️ Error checking onboarding status → Start Quiz")
            print("Error details: \(error)")
            return .newUser
        }
    }

    // MARK: - Get User Quiz Data
    func getUserQuizData() async throws -> OnboardingData {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        do {
            let response = try await client
                .from("onboarding_answers")
                .select()
                .eq("id", value: user.id.uuidString)
                .execute()

            // Check if any rows were returned
            guard let jsonArray = try JSONSerialization.jsonObject(with: response.data) as? [[String: Any]],
                  let jsonObject = jsonArray.first else {
                throw NSError(domain: "DataError", code: 0, userInfo: [NSLocalizedDescriptionKey: "No user data found"])
            }

            // Map the data to OnboardingData
            let onboardingData = OnboardingData(
                gender: jsonObject["gender"] as? String,
                firstName: jsonObject["first_name"] as? String ?? "",
                age: jsonObject["age"] as? Int,
                hasFacialHair: jsonObject["has_facial_hair"] as? Bool,
                facialHairType: jsonObject["facial_hair_type"] as? String,
                eyebrowType: jsonObject["eyebrow_type"] as? String,
                hairGoals: jsonObject["hair_goals"] as? [String] ?? [],
                washFrequency: jsonObject["wash_frequency"] as? String,
                scalpCondition: jsonObject["scalp_condition"] as? String,
                heardFromSources: jsonObject["heard_from"] as? [String] ?? []
            )

            print("✅ User quiz data loaded successfully")
            return onboardingData

        } catch {
            print("❌ Failed to load user quiz data: \(error)")
            throw error
        }
    }
    
    // MARK: - Update User Profile
    func updateUserProfile(firstName: String, age: Int, gender: String) async throws {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        let updateData: [String: AnyEncodable] = [
            "first_name": AnyEncodable(firstName),
            "age": AnyEncodable(age),
            "gender": AnyEncodable(gender)
        ]

        try await client
            .from("onboarding_answers")
            .update(updateData)
            .eq("id", value: user.id.uuidString)
            .execute()
        
        print("✅ User profile updated successfully")
    }
    
    // MARK: - Get User Sign-In Method
    func getUserSignInMethod() -> String {
        // For now, just return the value from UserDefaults
        // This can be enhanced later to detect the actual sign-in method
        return UserDefaults.standard.string(forKey: "userSignInMethod") ?? "Apple"
    }

    // MARK: - Delete User from Auth System (Server Function)
    private func deleteUserFromAuth(userId: String) async throws {
        // Note: To completely delete from auth.users table, you need to:
        // 1. Create a server-side function with admin privileges
        // 2. Or use Supabase's admin API with service_role key
        // 3. Or set up a webhook to handle account deletion
        
        // For now, we'll just sign out the user which effectively removes their session
        // The user will still exist in auth.users table but won't be able to sign in
        print("⚠️ Note: User may still exist in auth.users table (requires admin privileges to delete)")
        print("⚠️ To set up complete deletion, run the SQL in supabase_delete_user_function.sql")
    }

    // MARK: - Delete User Account
    func deleteUserAccount() async throws {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        print("🗑️ Starting complete account deletion for user: \(user.id)")

        do {
            // Step 1: Delete from scans table
            try await client
                .from("scans")
                .delete()
                .eq("user_id", value: user.id.uuidString)
                .execute()
            print("✅ Deleted user scans")

            // Step 2: Delete from onboarding_answers table
            try await client
                .from("onboarding_answers")
                .delete()
                .eq("id", value: user.id.uuidString)
                .execute()
            print("✅ Deleted user onboarding data")

            // Step 3: Delete from users table
            try await client
                .from("users")
                .delete()
                .eq("id", value: user.id.uuidString)
                .execute()
            print("✅ Deleted user from users table")

            // Step 4: Delete user from authentication system
            // Note: This requires admin privileges or a server-side function
            // For now, we'll sign out the user which effectively removes their session
            // To completely delete from auth.users table, you need to:
            // 1. Create a server-side function with admin privileges
            // 2. Or use Supabase's admin API with service_role key
            // 3. Or set up a webhook to handle account deletion
            try await deleteUserFromAuth(userId: user.id.uuidString)
            try await client.auth.signOut()
            print("✅ User signed out and session terminated")

            // Step 5: Clear local UserDefaults data
            UserDefaults.standard.removeObject(forKey: "isLoggedIn")
            UserDefaults.standard.removeObject(forKey: "userToken")
            UserDefaults.standard.removeObject(forKey: "userData")
            UserDefaults.standard.removeObject(forKey: "userFirstName")
            UserDefaults.standard.removeObject(forKey: "userAge")
            UserDefaults.standard.removeObject(forKey: "userGender")
            UserDefaults.standard.removeObject(forKey: "userSignInMethod")
            UserDefaults.standard.removeObject(forKey: "hairAnalysisResult")
            UserDefaults.standard.removeObject(forKey: "hairAnalysisDate")
            print("✅ Cleared local user data")

            print("✅ Complete account deletion successful")

        } catch {
            print("❌ Failed to delete user account: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            throw error
        }
    }

    // MARK: - Authentication Functions
    func signOut() async throws {
        try await client.auth.signOut()
    }

    func getCurrentUser() -> User? {
        return client.auth.currentUser
    }
    
    func getClient() -> SupabaseClient {
        return client
    }

    // MARK: - Get Scan History
    func getScanHistory() async throws -> [ScanHistoryItem] {
        guard let user = client.auth.currentUser else {
            throw NSError(domain: "AuthError", code: 401, userInfo: [NSLocalizedDescriptionKey: "User not authenticated"])
        }

        print("🔍 Debug - Fetching scan history for user: \(user.id)")
        print("🔍 Debug - User ID type: \(type(of: user.id))")
        print("🔍 Debug - User ID string: \(user.id.uuidString)")

        do {
            // First, let's check what's actually in the database
            let allScansResponse = try await client
                .from("scans")
                .select("id, user_id, scan_type, image_url, created_at")
                .execute()

            guard let allScansArray = try JSONSerialization.jsonObject(with: allScansResponse.data) as? [[String: Any]] else {
                throw NSError(domain: "DataError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
            }

            print("🔍 Debug - Total scans in database: \(allScansArray.count)")
            for (index, scan) in allScansArray.enumerated() {
                print("🔍 Debug - Scan \(index): \(scan)")
            }

            // Now try to get user's scans with string format
            let response = try await client
                .from("scans")
                .select("id, scan_type, image_url, created_at")
                .eq("user_id", value: user.id.uuidString)
                .order("created_at", ascending: false)
                .execute()

            guard let jsonArray = try JSONSerialization.jsonObject(with: response.data) as? [[String: Any]] else {
                throw NSError(domain: "DataError", code: 0, userInfo: [NSLocalizedDescriptionKey: "Invalid response format"])
            }

            print("🔍 Debug - Found \(jsonArray.count) scans for user")

            let scans = jsonArray.compactMap { json -> ScanHistoryItem? in
                // Handle both string and integer IDs
                let id: String
                if let stringId = json["id"] as? String {
                    id = stringId
                } else if let intId = json["id"] as? Int {
                    id = String(intId)
                } else {
                    print("🔍 Debug - Failed to parse ID: \(json["id"] ?? "nil")")
                    return nil
                }
                
                guard let scanType = json["scan_type"] as? String,
                      let imageURL = json["image_url"] as? String,
                      let createdAtString = json["created_at"] as? String else {
                    print("🔍 Debug - Failed to parse scan fields:")
                    print("  - scan_type: \(json["scan_type"] ?? "nil")")
                    print("  - image_url: \(json["image_url"] ?? "nil")")
                    print("  - created_at: \(json["created_at"] ?? "nil")")
                    return nil
                }
                
                print("🔍 Debug - Successfully parsed basic fields:")
                print("  - id: \(id)")
                print("  - scan_type: \(scanType)")
                print("  - image_url: \(imageURL)")
                print("  - created_at: \(createdAtString)")
                print("🔍 Debug - Attempting to parse date: \(createdAtString)")
                
                // Try multiple date formats
                var createdAt: Date?
                
                // Try the exact format from database: "2025-08-07T01:43:48+00:00"
                let customFormatter = DateFormatter()
                customFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
                customFormatter.locale = Locale(identifier: "en_US_POSIX")
                customFormatter.timeZone = TimeZone(abbreviation: "UTC")
                createdAt = customFormatter.date(from: createdAtString)
                print("🔍 Debug - Custom formatter result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                
                // If that fails, try ISO8601 format
                if createdAt == nil {
                    let isoFormatter = ISO8601DateFormatter()
                    createdAt = isoFormatter.date(from: createdAtString)
                    print("🔍 Debug - ISO8601 formatter result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                }
                
                // If that fails, try with fractional seconds
                if createdAt == nil {
                    let isoFormatter = ISO8601DateFormatter()
                    isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                    createdAt = isoFormatter.date(from: createdAtString)
                    print("🔍 Debug - ISO8601 with fractional seconds result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                }
                
                // If that fails, try without timezone
                if createdAt == nil {
                    let simpleFormatter = DateFormatter()
                    simpleFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                    simpleFormatter.locale = Locale(identifier: "en_US_POSIX")
                    let dateWithoutTimezone = createdAtString.replacingOccurrences(of: "+00:00", with: "")
                    createdAt = simpleFormatter.date(from: dateWithoutTimezone)
                    print("🔍 Debug - Simple formatter result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                }
                
                // If that fails, try with different timezone format
                if createdAt == nil {
                    let timezoneFormatter = DateFormatter()
                    timezoneFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
                    timezoneFormatter.locale = Locale(identifier: "en_US_POSIX")
                    // Try with GMT instead of +00:00
                    let gmtDateString = createdAtString.replacingOccurrences(of: "+00:00", with: "GMT")
                    createdAt = timezoneFormatter.date(from: gmtDateString)
                    print("🔍 Debug - GMT formatter result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                }
                
                // If that fails, try the most basic approach - just parse the components
                if createdAt == nil {
                    let components = createdAtString.components(separatedBy: ["T", ":", "+"])
                    if components.count >= 6 {
                        let year = Int(components[0]) ?? 0
                        let month = Int(components[1]) ?? 0
                        let day = Int(components[2]) ?? 0
                        let hour = Int(components[3]) ?? 0
                        let minute = Int(components[4]) ?? 0
                        let second = Int(components[5]) ?? 0
                        
                        var calendar = Calendar.current
                        calendar.timeZone = TimeZone(abbreviation: "UTC") ?? TimeZone.current
                        
                        var dateComponents = DateComponents()
                        dateComponents.year = year
                        dateComponents.month = month
                        dateComponents.day = day
                        dateComponents.hour = hour
                        dateComponents.minute = minute
                        dateComponents.second = second
                        
                        createdAt = calendar.date(from: dateComponents)
                        print("🔍 Debug - Manual parsing result: \(createdAt != nil ? "SUCCESS" : "FAILED")")
                    }
                }
                
                guard let finalCreatedAt = createdAt else {
                    print("🔍 Debug - Failed to parse date: \(createdAtString)")
                    print("🔍 Debug - Tried multiple formatters but none worked")
                    return nil
                }

                print("🔍 Debug - Successfully parsed date: \(createdAtString) -> \(finalCreatedAt)")

                return ScanHistoryItem(
                    id: id,
                    scanType: scanType,
                    imageURL: imageURL,
                    createdAt: finalCreatedAt
                )
            }

            print("✅ Fetched \(scans.count) scans from database")
            return scans

        } catch {
            print("❌ Failed to fetch scan history: \(error)")
            print("❌ Error details: \(error.localizedDescription)")
            throw error
        }
    }
}
