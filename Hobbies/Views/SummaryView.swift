

import SwiftUI

struct SummaryView: View {
    let profile: Profile
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox("Profile") {
                    SummaryRow(label: "Name", value: profile.name)
                    SummaryRow(label: "Occupation", value: profile.occupation)
                    SummaryRow(label: "Email", value: profile.email)
                }
                
                GroupBox("Hobbies") {
                    if profile.hobbies.isEmpty {
                        Text("No hobbies provided.")
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(profile.hobbies, id: \.self) { hobby in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("•")
                                    Text(hobby)
                                }
                            }
                        }
                    }
                }
                
                Button("Go Back") { dismiss() }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .bold()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .padding(.top, 8)
            }
            .padding(16)
        }
        .navigationTitle("Profile Summary")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SummaryRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(label):").font(.subheadline).bold()
            Text(value).font(.subheadline)
            Spacer()
        }
    }
}
