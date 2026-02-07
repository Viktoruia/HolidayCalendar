import SwiftUI

struct WishlistRow: View {
    let wishlist: Wishlist
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @State private var ownerName: String?
    @State private var isLoadingOwner = false
    
    private var isMyWishlist: Bool {
        wishlist.userId == FirebaseManager.shared.currentUserId
    }
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(wishlist.theme.color).opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: wishlist.theme.icon)
                    .font(.system(size: 16))
                    .foregroundColor(Color(wishlist.theme.color))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(wishlist.title)
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if !isMyWishlist {
                        Image(systemName: "person.fill")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .help("Вишлист друга")
                    }
                    
                    Spacer()
                    
                    Image(systemName: wishlist.privacy.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .help(wishlist.privacy.description)
                }
                
                if let description = wishlist.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                HStack {
                    Text(wishlist.theme.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if isMyWishlist {
                        Text("Мой")
                            .font(.caption2)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(4)
                    } else {
                        ownerInfoView
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .task {
            await loadOwnerInfo()
        }
    }
    
    private var ownerInfoView: some View {
        Group {
            if isLoadingOwner {
                ProgressView()
                    .scaleEffect(0.5)
            } else if let ownerName = ownerName {
                Text(ownerName)
                    .font(.caption2)
                    .foregroundColor(.green)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(4)
            } else {
                Text("Друг")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private func loadOwnerInfo() async {
        guard !isMyWishlist else { return }
        
        isLoadingOwner = true
        if let ownerInfo = await wishlistVM.getWishlistOwner(for: wishlist) {
            ownerName = ownerInfo.name
        }
        isLoadingOwner = false
    }
}
