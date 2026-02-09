import SwiftUI

struct WishlistRow: View {
    let wishlist: Wishlist
    let ownerName: String?
    let isMyWishlist: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(wishlist.theme.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: wishlist.theme.icon)
                    .font(.system(size: 16))
                    .foregroundColor(wishlist.theme.color)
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
                    }
                    
                    Spacer()
                    
                    Image(systemName: wishlist.privacy.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)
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
                    } else if let ownerName = ownerName {
                        Text(ownerName)
                            .font(.caption2)
                            .foregroundColor(.green)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}
