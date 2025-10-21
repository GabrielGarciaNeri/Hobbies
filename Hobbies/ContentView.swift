

import SwiftUI
import CoreData
import UniformTypeIdentifiers

struct ProfileBackup: Codable {
    var name: String
    var occupation: String
    var email: String
    var hobbies: [String]
}

struct JSONDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data = Data()) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct Profile {
    var name: String
    var occupation: String
    var email: String
    var hobbies: [String]
}

struct ContentView: View {
    // Persisted profile fields
    @AppStorage("profile_name") private var name: String = "John Doe"
    @AppStorage("profile_occupation") private var occupation: String = "Software Engineer"
    @AppStorage("profile_email") private var email: String = "john.doe@example.com"

    // Core Data
    @Environment(\.managedObjectContext) private var ctx
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Hobby.createdAt, ascending: true)],
        animation: .default
    ) private var hobbies: FetchedResults<Hobby>

    // UI state
    @State private var newHobby = ""

    private var currentProfile: Profile {
        Profile(
            name: name,
            occupation: occupation,
            email: email,
            hobbies: hobbies.compactMap { $0.name }
        )
    }

    // File Export/Import state
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var exportData: Data?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // Profile card
                    ProfileCard(name: $name, occupation: $occupation, email: $email)

                    // Hobbies card
                    HobbiesCard(
                        hobbies: hobbies.map { $0.name ?? "" },
                        newHobby: $newHobby,
                        addHobby: addHobby,
                        deleteAt: deleteHobby
                    )

                    // Summary
                    NavigationLink {
                        SummaryView(profile: currentProfile)
                    } label: {
                        Text("View Summary")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .bold()
                            .background(
                                LinearGradient(colors: [.purple, .pink],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .padding(.top, 4)

                    // Export / Import buttons
                    HStack(spacing: 12) {
                        Button {
                            prepareExport()
                        } label: {
                            Label("Export", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .bold()
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }

                        Button {
                            isImporting = true
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .bold()
                                .background(Color.green)
                                .foregroundColor(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(.top, 8)

                    // Attach pickers to the same VStack
                    .fileExporter(
                        isPresented: $isExporting,
                        document: exportData.map { JSONDocument(data: $0) },
                        contentType: .json,
                        defaultFilename: "ProfileBackup"
                    ) { result in
                        switch result {
                        case .success(let url):
                            print("✅ Exported to:", url.path)
                        case .failure(let error):
                            print("❌ Export failed:", error.localizedDescription)
                        }
                    }
                    .fileImporter(
                        isPresented: $isImporting,
                        allowedContentTypes: [.json],
                        allowsMultipleSelection: false,
                        onCompletion: handleImport
                    )
                }
                .padding(16)
            }
            .navigationTitle("Profile Management")
        }
    }
}

// MARK: - Actions
private extension ContentView {
    func addHobby() {
        let trimmed = newHobby.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let h = Hobby(context: ctx)
        h.id = UUID()
        h.name = trimmed
        h.createdAt = Date()
        save()
        newHobby = ""
    }

    func deleteHobby(_ offsets: IndexSet) {
        for index in offsets {
            let hobby = hobbies[index]
            ctx.delete(hobby)
        }
        save()
    }

    func save() {
        do { try ctx.save() } catch { print("Core Data save error:", error.localizedDescription) }
    }
}

// MARK: - Export & Import helpers
private extension ContentView {
    func prepareExport() {
        let backup = ProfileBackup(
            name: name,
            occupation: occupation,
            email: email,
            hobbies: hobbies.map { $0.name ?? "" }
        )
        do {
            exportData = try JSONEncoder().encode(backup)
            isExporting = true
        } catch {
            print("❌ Failed to prepare export:", error.localizedDescription)
        }
    }

    func handleImport(result: Result<[URL], Error>) {
        do {
            guard let fileURL = try result.get().first else { return }
            let data = try Data(contentsOf: fileURL)
            let backup = try JSONDecoder().decode(ProfileBackup.self, from: data)

            // Update AppStorage
            name = backup.name
            occupation = backup.occupation
            email = backup.email

            // Replace Core Data hobbies
            for hobby in hobbies { ctx.delete(hobby) }
            for hobbyName in backup.hobbies {
                let h = Hobby(context: ctx)
                h.id = UUID()
                h.name = hobbyName
                h.createdAt = Date()
            }
            try ctx.save()
            print("✅ Imported:", fileURL.lastPathComponent)
        } catch {
            print("❌ Import failed:", error.localizedDescription)
        }
    }
}

// MARK: - Subviews
private struct ProfileCard: View {
    @Binding var name: String
    @Binding var occupation: String
    @Binding var email: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Name:").font(.subheadline).bold()
            TextField("Name", text: $name).textFieldStyle(.roundedBorder)

            Text("Occupation:").font(.subheadline).bold()
            TextField("Occupation", text: $occupation).textFieldStyle(.roundedBorder)

            Text("Email:").font(.subheadline).bold()
            TextField("Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
        }
        .padding(14)
        .background(Color.blue.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

private struct HobbiesCard: View {
    let hobbies: [String]
    @Binding var newHobby: String
    var addHobby: () -> Void
    var deleteAt: (IndexSet) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hobbies:").font(.subheadline).bold()

            // List in ScrollView needs a height
            List {
                ForEach(hobbies, id: \.self) { hobby in
                    Text(hobby)
                }
                .onDelete(perform: deleteAt)
            }
            .frame(minHeight: 160, maxHeight: 240)

            HStack(spacing: 10) {
                TextField("Enter new hobby", text: $newHobby)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addHobby)

                Button("Add Hobby", action: addHobby)
                    .bold()
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(colors: [.blue, .indigo],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(14)
        .background(Color.green.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
