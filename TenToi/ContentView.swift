import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Vũ Đức Đại")
            .font(.largeTitle)
            .fontWeight(.bold)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
}
