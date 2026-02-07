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
            }
            
            if let link = item.link, !link.isEmpty {
                Link(destination: URL(string: link) ?? URL(string: "https://apple.com")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.caption2)
                        Text("Ссылка на подарок")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
            
            HStack {
                Image(systemName: item.priority.icon)
                    .foregroundColor(
                        item.priority == .critical ? .red :
                        item.priority == .high ? .orange :
                        item.priority == .medium ? .blue : .green
                    )
                
                Text(item.priority.rawValue)
                    .font(.caption2)
                    .foregroundColor(
                        item.priority == .critical ? .red :
                        item.priority == .high ? .orange :
                        item.priority == .medium ? .blue : .green
                    )
                
                Spacer()
                
                if item.isReserved {
                    Text("Забронировано")
                        .font(.caption2)
                        .foregroundColor(.orange)
                } else if item.isGifted {
                    Text("Подарено")
                        .font(.caption2)
                        .foregroundColor(.gray)
                } else {
                    Text("Доступно")
                        .font(.caption2)
                        .foregroundColor(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
