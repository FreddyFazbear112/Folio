import Foundation

/// Online community features are paused while Folio is shipped as a
/// self-contained, local-first app. No Firebase SDK or remote account is used.
struct CommunityService {
    func saveProfile(name: String, bio: String, avatarURL: String?, userID: String) async throws {
        throw CommunityAPIError.setupRequired
    }

    func loadProfile(userID: String) async throws -> (name: String, bio: String, avatarURL: String?)? {
        return nil
    }

    func uploadAvatar(_ data: Data, userID: String) async throws -> URL {
        throw CommunityAPIError.setupRequired
    }

    func fetchPosts() async throws -> [CommunityPost] { [] }

    func publish(_ post: CommunityPost, userID: String) async throws {
        throw CommunityAPIError.setupRequired
    }

    func addComment(_ text: String, postID: String, userID: String, displayName: String) async throws {
        throw CommunityAPIError.setupRequired
    }

    func fetchComments(postID: String) async throws -> [String] { [] }

    func setLiked(_ liked: Bool, postID: String) async throws {
        throw CommunityAPIError.setupRequired
    }
}

enum CommunityAPIError: LocalizedError {
    case signInRequired
    case setupRequired
    case server(String)

    var errorDescription: String? {
        switch self {
        case .signInRequired:
            return "Online accounts are temporarily paused."
        case .setupRequired:
            return "The Reading Room will return in a future Folio update. Your local library is unaffected."
        case .server(let message):
            return message
        }
    }
}
