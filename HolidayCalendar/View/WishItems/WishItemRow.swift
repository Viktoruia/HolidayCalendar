import SwiftUI

struct WishItemRow: View {
    let item: WishItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.title)
                    .font(.body)
                    .fontWeight(.medium)
                
                Spacer()
            }
            
            if let description = item.description, !description.isEmpty {
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            if let link = item.link, !link.isEmpty,
               let url = URL(string: link) ?? URL(string: "https://\(link)") {
                Link(destination: url) {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.caption2)
                        Text("Ссылка на товар")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
            
            HStack {
                Image(systemName: item.priority.icon)
                    .foregroundColor(item.priority.color)
                
                Text(item.priority.rawValue)
                    .font(.caption2)
                    .foregroundColor(item.priority.color)
                
                Spacer()
                
                statusBadge
            }
        }
        .padding(.vertical, 4)
    }
    
    private var statusBadge: some View {
        Text(item.status.description)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(item.status.color.opacity(0.2))
            .foregroundColor(item.status.color)
            .cornerRadius(4)
    }
}
